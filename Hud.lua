local _, ns = ...
local L = ns.L

local Core = ns.Core

local Hud = {}
ns.Hud = Hud

local MASK_SQUARE = "Interface\\BUTTONS\\WHITE8X8"
local MASK_ROUND_DEFAULT = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local DRAG_HINT_DEFAULT = L["DRAG_HINT"]

local hostFrame = nil
local backdropDisc = nil
local dragBorder = nil
local dragHint = nil
local resizeHandle = nil
local isResizing = false
local resizeStartSize = nil
local resizeStartDist = nil
local controlBar = nil
local controlButtons = {}

local snapshot = nil
local pendingHudState = nil
local pendingLayoutApply = false
local pendingRotateRestore = nil
local suspendedByInstance = false

local function IsWidgetProtectedInCombat(widget)
	if not (widget and InCombatLockdown and InCombatLockdown()) then
		return false
	end
	if widget.IsProtected and widget:IsProtected() then
		return true
	end
	return false
end

local function ReadBoolMethod(obj, methodName, defaultVal)
	local fn = obj and obj[methodName]
	if type(fn) == "function" then
		local ok, val = pcall(fn, obj)
		if ok and type(val) == "boolean" then
			return val
		end
	end
	return defaultVal
end

local function IsPreservedMinimapButton(child)
	if type(child) ~= "table" then
		return false
	end
	local name = child.GetName and child:GetName() or ""
	if type(name) ~= "string" or name == "" then
		return false
	end
	if name == "ForeverFarmradarMinimapButton" then
		return true
	end
	if name:find("ButtonSink", 1, true) or name:find("ButtonBag", 1, true) then
		return true
	end
	return false
end

local function CollectChromeTargets()
	local targets = {}
	local added = {}

	local function AddTarget(obj)
		if type(obj) == "table" and not added[obj] then
			added[obj] = true
			targets[#targets + 1] = obj
		end
	end

	local namedChrome = {
		"MinimapBackdrop",
		"MinimapCompassTexture",
		"MinimapBorder",
		"MinimapBorderTop",
		"MinimapZoomIn",
		"MinimapZoomOut",
		"MinimapZoneTextButton",
		"MiniMapTracking",
		"MiniMapTrackingButton",
		"MiniMapMailFrame",
		"MiniMapBattlefieldFrame",
		"MiniMapWorldMapButton",
		"GameTimeFrame",
		"TimeManagerClockButton",
		"EQOLBORDER",
		"EQOLMINIMAPBACKGROUND",
		"EQOLMINIMAPBACKGROUNDBORDER",
	}
	for _, globalName in ipairs(namedChrome) do
		local obj = rawget(_G, globalName)
		if obj then
			AddTarget(obj)
		end
	end

	if Minimap and Minimap.GetChildren then
		local ok, children = pcall(function()
			return { Minimap:GetChildren() }
		end)
		if ok and type(children) == "table" then
			for _, child in ipairs(children) do
				if type(child) == "table" and child ~= hostFrame and not IsPreservedMinimapButton(child) then
					local objType = child.GetObjectType and child:GetObjectType() or ""
					local name = child.GetName and child:GetName() or ""
					local isChromeName = type(name) == "string" and (
						name:find("Button", 1, true)
						or name:find("Border", 1, true)
						or name:find("Backdrop", 1, true)
						or name:find("Compass", 1, true)
						or name:find("SexyMap", 1, true)
						or name:find("LibDBIcon", 1, true)
						or name:find("Clock", 1, true)
					)
					if objType == "Button" or isChromeName then
						AddTarget(child)
					end
				end
			end
		end
	end

	return targets
end

local function CollectPinnedButtons()
	local pinned = {}
	if not (Minimap and Minimap.GetChildren) then
		return pinned
	end
	local ok, children = pcall(function()
		return { Minimap:GetChildren() }
	end)
	if not (ok and type(children) == "table") then
		return pinned
	end
	for _, child in ipairs(children) do
		local cName = child.GetName and child:GetName() or ""
		local isOwnBtn = (cName == "ForeverFarmradarMinimapButton")
		if IsPreservedMinimapButton(child) and (isOwnBtn or (child.IsShown and child:IsShown())) and not IsWidgetProtectedInCombat(child) then
			local cx, cy
			if child.GetCenter then
				cx, cy = child:GetCenter()
			end
			local effScale = child.GetEffectiveScale and child:GetEffectiveScale() or nil
			local origPoints = {}
			local numPts = child.GetNumPoints and child:GetNumPoints() or 0
			for i = 1, numPts do
				local pt, relTo, relPt, xOfs, yOfs = child:GetPoint(i)
				if pt then
					origPoints[#origPoints + 1] = { pt, relTo, relPt, xOfs or 0, yOfs or 0 }
				end
			end
			pinned[#pinned + 1] = {
				widget = child,
				origParent = child.GetParent and child:GetParent() or Minimap,
				origPoints = origPoints,
				origScale = child.GetScale and child:GetScale() or 1,
				origStrata = child.GetFrameStrata and child:GetFrameStrata() or nil,
				origLevel = child.GetFrameLevel and child:GetFrameLevel() or nil,
				cx = cx,
				cy = cy,
				effScale = effScale,
			}
		end
	end
	return pinned
end

local function PinPreservedButtons(pinnedList)
	if type(pinnedList) ~= "table" or #pinnedList == 0 or not UIParent then
		return
	end
	local uiScale = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	if not (Core.IsFiniteNumber(uiScale) and uiScale > 0) then
		uiScale = 1
	end
	for _, item in ipairs(pinnedList) do
		local w = item.widget
		if w and not IsWidgetProtectedInCombat(w) then
			local targetScale = (Core.IsFiniteNumber(item.effScale) and item.effScale > 0) and (item.effScale / uiScale) or (item.origScale or 1)
			pcall(w.SetParent, w, UIParent)
			if w.SetScale then
				pcall(w.SetScale, w, targetScale)
			end
			if Core.IsFiniteNumber(item.cx) and Core.IsFiniteNumber(item.cy) and w.ClearAllPoints and w.SetPoint then
				pcall(w.ClearAllPoints, w)
				pcall(w.SetPoint, w, "CENTER", UIParent, "BOTTOMLEFT", item.cx, item.cy)
			end
			if item.origStrata and w.SetFrameStrata then
				pcall(w.SetFrameStrata, w, item.origStrata)
			end
			if item.origLevel and w.SetFrameLevel then
				pcall(w.SetFrameLevel, w, item.origLevel)
			end
			item.pinned = true
		end
	end
end

local function RestorePinnedButtons(pinnedList)
	if type(pinnedList) ~= "table" then
		return
	end
	for _, item in ipairs(pinnedList) do
		local w = item.widget
		if item.pinned and w and not IsWidgetProtectedInCombat(w) and w.GetParent and w:GetParent() == UIParent then
			pcall(w.SetParent, w, item.origParent or Minimap)
			if w.SetScale and item.origScale then
				pcall(w.SetScale, w, item.origScale)
			end
			if w.ClearAllPoints and w.SetPoint and type(item.origPoints) == "table" and #item.origPoints > 0 then
				pcall(w.ClearAllPoints, w)
				for _, p in ipairs(item.origPoints) do
					pcall(w.SetPoint, w, p[1], p[2], p[3], p[4], p[5])
				end
			end
			if item.origStrata and w.SetFrameStrata then
				pcall(w.SetFrameStrata, w, item.origStrata)
			end
			if item.origLevel and w.SetFrameLevel then
				pcall(w.SetFrameLevel, w, item.origLevel)
			end
		end
	end
end

local function CaptureSnapshot()
	if snapshot or not Minimap then
		return
	end

	local points = {}
	local numPoints = Minimap.GetNumPoints and Minimap:GetNumPoints() or 0
	for i = 1, numPoints do
		local point, relTo, relPoint, xOfs, yOfs = Minimap:GetPoint(i)
		if point then
			points[#points + 1] = { point, relTo, relPoint, xOfs or 0, yOfs or 0 }
		end
	end

	local hiddenList = {}
	for _, target in ipairs(CollectChromeTargets()) do
		if target.IsShown and target.Hide then
			hiddenList[#hiddenList + 1] = {
				widget = target,
				wasShown = target:IsShown() == true,
			}
		end
	end

	local pinnedList = CollectPinnedButtons()

	local rotateVal = pendingRotateRestore
	pendingRotateRestore = nil
	if rotateVal == nil and type(GetCVar) == "function" then
		rotateVal = GetCVar("rotateMinimap")
	end

	snapshot = {
		parent = Minimap:GetParent() or UIParent,
		points = points,
		width = (Minimap.GetWidth and Minimap:GetWidth()) or 140,
		height = (Minimap.GetHeight and Minimap:GetHeight()) or 140,
		scale = (Minimap.GetScale and Minimap:GetScale()) or 1,
		alpha = (Minimap.GetAlpha and Minimap:GetAlpha()) or 1,
		strata = (Minimap.GetFrameStrata and Minimap:GetFrameStrata()) or "BACKGROUND",
		level = (Minimap.GetFrameLevel and Minimap:GetFrameLevel()) or 1,
		mouseEnabled = ReadBoolMethod(Minimap, "IsMouseEnabled", true),
		mouseClickEnabled = ReadBoolMethod(Minimap, "IsMouseClickEnabled", true),
		mouseMotionEnabled = ReadBoolMethod(Minimap, "IsMouseMotionEnabled", true),
		wasSquare = (type(GetMinimapShape) == "function" and GetMinimapShape() == "SQUARE") or false,
		rotateMinimap = rotateVal,
		hiddenList = hiddenList,
		pinnedList = pinnedList,
	}
end

local function RestoreFromSnapshot()
	if not (snapshot and Minimap) then
		return true
	end
	if IsWidgetProtectedInCombat(Minimap) then
		return false
	end

	local snap = snapshot
	Minimap:SetParent(snap.parent or UIParent)
	Minimap:ClearAllPoints()
	if #snap.points > 0 then
		for _, p in ipairs(snap.points) do
			Minimap:SetPoint(p[1], p[2], p[3], p[4], p[5])
		end
	else
		Minimap:SetPoint("TOPRIGHT", MinimapCluster or UIParent, "TOPRIGHT", -10, -25)
	end

	if snap.scale and Minimap.SetScale then
		Minimap:SetScale(snap.scale)
	end
	if snap.width and snap.height and Minimap.SetSize then
		Minimap:SetSize(snap.width, snap.height)
	end
	if Minimap.SetAlpha then
		Minimap:SetAlpha(snap.alpha or 1)
	end
	if Minimap.SetFrameStrata and snap.strata then
		Minimap:SetFrameStrata(snap.strata)
	end
	if Minimap.SetFrameLevel and snap.level then
		Minimap:SetFrameLevel(snap.level)
	end
	if Minimap.EnableMouse then
		Minimap:EnableMouse(snap.mouseEnabled)
	end
	if Minimap.SetMouseClickEnabled then
		Minimap:SetMouseClickEnabled(snap.mouseClickEnabled)
	end
	if Minimap.SetMouseMotionEnabled then
		Minimap:SetMouseMotionEnabled(snap.mouseMotionEnabled)
	end
	if Minimap.SetMaskTexture then
		Minimap:SetMaskTexture(snap.wasSquare and MASK_SQUARE or MASK_ROUND_DEFAULT)
	end

	for _, item in ipairs(snap.hiddenList) do
		local w = item.widget
		if w and w.SetShown and not IsWidgetProtectedInCombat(w) then
			pcall(w.SetShown, w, item.wasShown)
		end
	end

	RestorePinnedButtons(snap.pinnedList)

	if snap.rotateMinimap ~= nil and type(SetCVar) == "function" then
		if InCombatLockdown and InCombatLockdown() then
			pendingRotateRestore = snap.rotateMinimap
		elseif GetCVar("rotateMinimap") ~= snap.rotateMinimap then
			pcall(SetCVar, "rotateMinimap", snap.rotateMinimap)
			pendingRotateRestore = nil
		else
			pendingRotateRestore = nil
		end
	end

	snapshot = nil
	return true
end

local CONTROL_BUTTON_ORDER = { "close", "drag", "bg", "opt" }

local function LayoutControlBar()
	if not controlBar then
		return
	end
	local x = 4
	for _, key in ipairs(CONTROL_BUTTON_ORDER) do
		local btn = controlButtons[key]
		if btn then
			local textW = (btn.fs and btn.fs.GetStringWidth and btn.fs:GetStringWidth()) or 0
			local minW = btn.minWidth or 44
			local w = math.max(minW, math.ceil(textW + 14))
			btn:SetSize(w, 18)
			btn:ClearAllPoints()
			btn:SetPoint("LEFT", controlBar, "LEFT", x, 0)
			x = x + w + 4
		end
	end
	controlBar:SetWidth(math.max(200, x))
end

local function UpdateControlBarVisuals()
	local opts = Core.GetOptions()
	if controlBar then
		controlBar:SetShown(Core.hudShown and opts.showControlBar)
	end
	if controlButtons.drag then
		controlButtons.drag:SetText(opts.dragUnlocked and L["BAR_LOCK"] or L["BAR_MOVE"])
	end
	if controlButtons.bg then
		controlButtons.bg:SetText(opts.bgFade >= 95 and L["BAR_BG_OFF"] or string.format(L["BAR_BG_PCT"], 100 - opts.bgFade))
	end
	LayoutControlBar()
end

local function GetDynamicOffsetBounds(hudSize)
	local bX = ns.OPTION_BOUNDS.offsetX
	local bY = ns.OPTION_BOUNDS.offsetY
	local halfSize = (hudSize or ns.DEFAULTS.hudSize) * 0.5
	local uiW = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 0
	local uiH = UIParent and UIParent.GetHeight and UIParent:GetHeight() or 0
	local maxX = bX[2]
	local maxY = bY[2]
	if Core.IsFiniteNumber(uiW) and uiW > 0 then
		maxX = Core.Clamp(math.max(0, math.floor((uiW * 0.5) - halfSize + 0.5)), 0, bX[2])
	end
	if Core.IsFiniteNumber(uiH) and uiH > 0 then
		maxY = Core.Clamp(math.max(0, math.floor((uiH * 0.5) - halfSize + 0.5)), 0, bY[2])
	end
	return -maxX, maxX, -maxY, maxY
end

local function StopResizing(notify, skipApply)
	local wasResizing = isResizing
	isResizing = false
	resizeStartSize = nil
	resizeStartDist = nil
	if resizeHandle then
		resizeHandle:SetScript("OnUpdate", nil)
	end
	if dragHint then
		dragHint:SetText(DRAG_HINT_DEFAULT)
	end
	if wasResizing then
		local opts = Core.GetOptions()
		local hudSize = Core.Clamp(opts.hudSize, ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
		local minX, maxX, minY, maxY = GetDynamicOffsetBounds(hudSize)
		opts.offsetX = math.floor(Core.Clamp(opts.offsetX or 0, minX, maxX) + 0.5)
		opts.offsetY = math.floor(Core.Clamp(opts.offsetY or 0, minY, maxY) + 0.5)
		if (not skipApply) and Core.hudShown then
			Hud.ApplyLayout()
		end
		if notify and ns.Options and ns.Options.NotifyPosition then
			ns.Options.NotifyPosition()
		end
	end
end

local function EnsureHostFrame()
	if hostFrame then
		return hostFrame
	end

	local host = CreateFrame("Frame", "ForeverFarmradarHost", UIParent)
	host:SetSize(420, 420)
	host:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	host:SetFrameStrata("LOW")
	host:SetFrameLevel(2)
	host:SetClampedToScreen(true)
	host:SetMovable(true)
	host:RegisterForDrag("LeftButton")
	host:EnableMouse(false)
	host:Hide()

	local disc = host:CreateTexture(nil, "BACKGROUND")
	disc:SetAllPoints(host)
	disc:SetTexture(ns.TEX_DISC)
	disc:SetVertexColor(0.03, 0.05, 0.06, 0.28)
	backdropDisc = disc

	local border = CreateFrame("Frame", nil, host, "BackdropTemplate")
	border:SetAllPoints(host)
	border:SetFrameStrata("LOW")
	border:SetFrameLevel(host:GetFrameLevel() + 12)
	border:EnableMouse(false)
	border:SetBackdrop({
		edgeFile = "Interface\\Buttons\\WHITE8x8",
		edgeSize = 2,
	})
	border:SetBackdropBorderColor(1.0, 0.82, 0.15, 0.9)
	border:Hide()
	dragBorder = border

	local hint = border:CreateFontString(nil, "OVERLAY")
	hint:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
	hint:SetPoint("TOP", border, "BOTTOM", 0, -6)
	hint:SetTextColor(1.0, 0.85, 0.20, 1.0)
	hint:SetText(DRAG_HINT_DEFAULT)
	dragHint = hint

	-- Live-Resize-Griff unten rechts am Rahmen
	local grip = CreateFrame("Button", nil, border, "BackdropTemplate")
	grip:SetSize(22, 22)
	grip:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", 2, -2)
	grip:SetFrameStrata("MEDIUM")
	grip:SetFrameLevel(border:GetFrameLevel() + 2)
	grip:EnableMouse(true)
	grip:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Buttons\\WHITE8x8",
		edgeSize = 1,
	})
	grip:SetBackdropColor(0.08, 0.12, 0.14, 0.90)
	grip:SetBackdropBorderColor(1.0, 0.82, 0.15, 0.95)

	for i = 1, 3 do
		local barTex = grip:CreateTexture(nil, "OVERLAY")
		local span = 4 + i * 3
		barTex:SetSize(span, 2)
		barTex:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -3, 2 + (i - 1) * 4)
		barTex:SetColorTexture(1.0, 0.85, 0.25, 0.95)
	end

	grip:SetScript("OnEnter", function(self)
		self:SetBackdropBorderColor(0.35, 1.0, 0.65, 1.0)
		if GameTooltip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(L["RESIZE_TITLE"], 1, 0.85, 0.2)
			GameTooltip:AddLine(L["RESIZE_TIP"], 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)

	grip:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(1.0, 0.82, 0.15, 0.95)
		if GameTooltip then
			GameTooltip:Hide()
		end
	end)

	grip:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		local opts = Core.GetOptions()
		if not opts.dragUnlocked or IsWidgetProtectedInCombat(Minimap) then
			return
		end
		local initScale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
		local initCurX, initCurY = GetCursorPosition()
		local initCx, initCy = host:GetCenter()
		if not (
			Core.IsFiniteNumber(initScale) and initScale > 0
			and Core.IsFiniteNumber(initCurX) and Core.IsFiniteNumber(initCurY)
			and Core.IsFiniteNumber(initCx) and Core.IsFiniteNumber(initCy)
		) then
			return
		end
		resizeStartSize = Core.Clamp(opts.hudSize, ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
		resizeStartDist = math.max(math.abs((initCurX / initScale) - initCx), math.abs((initCurY / initScale) - initCy))
		isResizing = true
		self:SetScript("OnUpdate", function()
			local curOpts = Core.GetOptions()
			if not isResizing or not Core.hudShown or not curOpts.dragUnlocked or IsWidgetProtectedInCombat(Minimap) then
				StopResizing(true, false)
				return
			end
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
				StopResizing(true, false)
				return
			end
			local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
			if not Core.IsFiniteNumber(scale) or scale <= 0 then
				return
			end
			local curX, curY = GetCursorPosition()
			local cx, cy = host:GetCenter()
			if not (Core.IsFiniteNumber(curX) and Core.IsFiniteNumber(curY) and Core.IsFiniteNumber(cx) and Core.IsFiniteNumber(cy)) then
				return
			end
			local curDist = math.max(math.abs((curX / scale) - cx), math.abs((curY / scale) - cy))
			local delta = curDist - (resizeStartDist or curDist)
			local baseSize = resizeStartSize or curOpts.hudSize
			local targetSize = math.floor(Core.Clamp(baseSize + 2 * delta, ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2]) + 0.5)
			if targetSize ~= curOpts.hudSize then
				curOpts.hudSize = targetSize
				Hud.ApplyLayout()
			end
			if dragHint then
				dragHint:SetText(string.format(L["DRAG_HINT_SIZE"], curOpts.hudSize, curOpts.hudSize))
			end
		end)
	end)

	grip:SetScript("OnMouseUp", function(_, button)
		if button == "LeftButton" and isResizing then
			StopResizing(true, false)
		end
	end)

	grip:SetScript("OnHide", function()
		if isResizing then
			StopResizing(true, true)
		end
	end)
	resizeHandle = grip

	host:SetScript("OnHide", function(self)
		if isResizing then
			StopResizing(true, true)
		end
		self:StopMovingOrSizing()
	end)

	host:SetScript("OnDragStart", function(self)
		local opts = Core.GetOptions()
		if not isResizing and opts.dragUnlocked and not IsWidgetProtectedInCombat(Minimap) then
			self:StartMoving()
		end
	end)

	host:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local cx, cy = self:GetCenter()
		local ux, uy = UIParent:GetCenter()
		if cx and cy and ux and uy then
			local opts = Core.GetOptions()
			local hudSize = Core.Clamp(opts.hudSize, ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
			local minX, maxX, minY, maxY = GetDynamicOffsetBounds(hudSize)
			opts.offsetX = math.floor(Core.Clamp(cx - ux, minX, maxX) + 0.5)
			opts.offsetY = math.floor(Core.Clamp(cy - uy, minY, maxY) + 0.5)
			Hud.ApplyLayout()
			if ns.Options and ns.Options.NotifyPosition then
				ns.Options.NotifyPosition()
			end
		end
	end)

	-- Kompakte Steuerleiste oberhalb (oder bei oberer Kante unterhalb) des Radar-Kreises
	local bar = CreateFrame("Frame", "ForeverFarmradarControlBar", host, "BackdropTemplate")
	bar:SetSize(284, 24)
	bar:SetPoint("BOTTOM", host, "TOP", 0, 8)
	bar:SetClampedToScreen(true)
	bar:SetFrameStrata("MEDIUM")
	bar:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Buttons\\WHITE8x8",
		edgeSize = 1,
	})
	bar:SetBackdropColor(0.05, 0.08, 0.09, 0.78)
	bar:SetBackdropBorderColor(0.22, 0.65, 0.45, 0.75)

	local function MakeBarBtn(key, label, minWidth, onClick, tooltipText)
		local btn = CreateFrame("Button", nil, bar, "BackdropTemplate")
		btn.minWidth = minWidth
		btn:SetSize(minWidth, 18)
		btn:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8x8",
			edgeFile = "Interface\\Buttons\\WHITE8x8",
			edgeSize = 1,
		})
		btn:SetBackdropColor(0.11, 0.16, 0.18, 0.90)
		btn:SetBackdropBorderColor(0.32, 0.50, 0.42, 0.85)
		local fs = btn:CreateFontString(nil, "OVERLAY")
		fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
		fs:SetPoint("CENTER")
		fs:SetText(label)
		btn.fs = fs
		function btn:SetText(text)
			self.fs:SetText(text)
		end
		btn:SetScript("OnClick", onClick)
		btn:SetScript("OnEnter", function(self)
			self:SetBackdropBorderColor(0.35, 0.95, 0.65, 1.0)
			if GameTooltip then
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:SetText(tooltipText, 1, 1, 1)
				GameTooltip:Show()
			end
		end)
		btn:SetScript("OnLeave", function(self)
			self:SetBackdropBorderColor(0.32, 0.50, 0.42, 0.85)
			if GameTooltip then
				GameTooltip:Hide()
			end
		end)
		controlButtons[key] = btn
	end

	MakeBarBtn("close", L["BAR_OFF"], 44, function()
		Hud.SetShown(false)
	end, L["BAR_OFF_TIP"])

	MakeBarBtn("drag", L["BAR_MOVE"], 68, function()
		Hud.ToggleDragMode()
	end, L["BAR_MOVE_TIP"])

	MakeBarBtn("bg", L["BAR_BG"], 72, function()
		Hud.ToggleBackground()
	end, L["BAR_BG_TIP"])

	MakeBarBtn("opt", L["BAR_OPT"], 68, function()
		if ns.Options and ns.Options.Open then
			ns.Options.Open()
		end
	end, L["BAR_OPT_TIP"])

	controlBar = bar
	LayoutControlBar()
	hostFrame = host
	if ns.Overlay and ns.Overlay.Init then
		ns.Overlay.Init(host)
	end
	return host
end

function Hud.ApplyLayout()
	if not Core.hudShown then
		return
	end
	local host = EnsureHostFrame()
	local opts = Core.GetOptions()

	local hudSize = Core.Clamp(opts.hudSize, ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
	local hudAlpha = Core.Clamp(opts.hudAlpha, ns.OPTION_BOUNDS.hudAlpha[1], ns.OPTION_BOUNDS.hudAlpha[2]) / 100
	local dotScale = Core.Clamp(opts.dotScale, ns.OPTION_BOUNDS.dotScale[1], ns.OPTION_BOUNDS.dotScale[2])
	local bgAlpha = (1.0 - (Core.Clamp(opts.bgFade, ns.OPTION_BOUNDS.bgFade[1], ns.OPTION_BOUNDS.bgFade[2]) / 100)) * hudAlpha
	local discAlpha = (Core.Clamp(opts.backdropAlpha, ns.OPTION_BOUNDS.backdropAlpha[1], ns.OPTION_BOUNDS.backdropAlpha[2]) / 100) * hudAlpha
	local minX, maxX, minY, maxY = GetDynamicOffsetBounds(hudSize)
	local drawX = math.floor(Core.Clamp(opts.offsetX or 0, minX, maxX) + 0.5)
	local drawY = math.floor(Core.Clamp(opts.offsetY or 0, minY, maxY) + 0.5)

	local minimapProtected = IsWidgetProtectedInCombat(Minimap)
	if minimapProtected then
		pendingLayoutApply = true
	else
		pendingLayoutApply = false
		host:SetSize(hudSize, hudSize)
		host:ClearAllPoints()
		host:SetPoint("CENTER", UIParent, "CENTER", drawX, drawY)
	end

	if controlBar then
		local uiH = UIParent and UIParent.GetHeight and UIParent:GetHeight() or 0
		local placeBelow = Core.IsFiniteNumber(uiH) and uiH > 0 and ((drawY + (hudSize * 0.5) + 36) > (uiH * 0.5))
		controlBar:ClearAllPoints()
		if placeBelow then
			controlBar:SetPoint("TOP", host, "BOTTOM", 0, -8)
		else
			controlBar:SetPoint("BOTTOM", host, "TOP", 0, 8)
		end
		if dragHint then
			dragHint:ClearAllPoints()
			dragHint:SetPoint("TOP", dragBorder, "BOTTOM", 0, (placeBelow and opts.showControlBar) and -36 or -6)
		end
	end

	if backdropDisc then
		backdropDisc:SetVertexColor(0.02, 0.04, 0.05, discAlpha)
	end

	local unlockDrag = opts.dragUnlocked == true
	if (not unlockDrag) and isResizing then
		StopResizing(true, true)
	end
	host:EnableMouse(unlockDrag)
	if dragBorder then
		dragBorder:SetShown(unlockDrag)
	end

	if Minimap then
		if not minimapProtected then
			if Minimap.SetParent and Minimap:GetParent() ~= host then
				Minimap:SetParent(host)
			end
			Minimap:ClearAllPoints()
			Minimap:SetPoint("CENTER", host, "CENTER", 0, 0)
			Minimap:SetScale(dotScale)
			Minimap:SetSize(hudSize / dotScale, hudSize / dotScale)
			Minimap:SetFrameStrata("LOW")
			Minimap:SetFrameLevel(host:GetFrameLevel() + 1)

			local interactive = (not unlockDrag) and (not opts.clickThrough)
			if Minimap.EnableMouse then
				Minimap:EnableMouse(interactive)
			end
			if Minimap.SetMouseClickEnabled then
				Minimap:SetMouseClickEnabled(interactive)
			end
			if Minimap.SetMouseMotionEnabled then
				Minimap:SetMouseMotionEnabled(interactive)
			end
		end

		if Minimap.SetAlpha then
			Minimap:SetAlpha(bgAlpha)
		end

		if not (InCombatLockdown and InCombatLockdown()) and type(SetCVar) == "function" then
			pendingRotateRestore = nil
			local wantRotate = opts.autoRotate and "1" or "0"
			if GetCVar("rotateMinimap") ~= wantRotate then
				pcall(SetCVar, "rotateMinimap", wantRotate)
			end
		end
	end

	UpdateControlBarVisuals()
	if ns.Overlay and ns.Overlay.ApplyStyle then
		ns.Overlay.ApplyStyle()
	end
end

function Hud.SetShown(show, silent)
	local want = show and true or false
	local opts = Core.GetOptions()

	if want == Core.hudShown then
		pendingHudState = nil
		if not want then
			opts.hudActive = false
		end
		return
	end

	if IsWidgetProtectedInCombat(Minimap) then
		pendingHudState = want
		if not silent then
			Core.Print(L["HUD_COMBAT_QUEUED"], true)
		end
		if ns.Options and ns.Options.NotifyHUDState then
			ns.Options.NotifyHUDState()
		end
		return
	end

	if want then
		if opts.hideInInstance and IsInInstance and select(1, IsInInstance()) then
			suspendedByInstance = true
			if not silent then
				Core.Print(L["HUD_INSTANCE_PAUSED"], true)
			end
			if ns.Options and ns.Options.NotifyHUDState then
				ns.Options.NotifyHUDState()
			end
			return
		end
		suspendedByInstance = false
		if ns.Minimap and ns.Minimap.CaptureHomeBounds then
			ns.Minimap.CaptureHomeBounds()
		end
		local host = EnsureHostFrame()
		CaptureSnapshot()
		if snapshot then
			PinPreservedButtons(snapshot.pinnedList)
			for _, item in ipairs(snapshot.hiddenList) do
				local w = item.widget
				if w and w.Hide and not IsWidgetProtectedInCombat(w) then
					pcall(w.Hide, w)
				end
			end
		end
		if Minimap and Minimap.SetMaskTexture then
			Minimap:SetMaskTexture(ns.TEX_MASK)
		end
		pendingHudState = nil
		Core.hudShown = true
		opts.hudActive = true
		host:Show()
		Hud.ApplyLayout()
		if ns.Overlay and ns.Overlay.SetActive then
			ns.Overlay.SetActive(true)
		end
	else
		suspendedByInstance = false
		pendingHudState = nil
		if ns.Overlay and ns.Overlay.SetActive then
			ns.Overlay.SetActive(false)
		end
		Core.hudShown = false
		opts.hudActive = false
		if RestoreFromSnapshot() then
			if hostFrame then
				hostFrame:Hide()
			end
		else
			pendingHudState = false
			Core.hudShown = true
			if ns.Options and ns.Options.NotifyHUDState then
				ns.Options.NotifyHUDState()
			end
			return
		end
	end

	if ns.Minimap and ns.Minimap.Refresh then
		ns.Minimap.Refresh()
	end
	if ns.Options and ns.Options.NotifyHUDState then
		ns.Options.NotifyHUDState()
	end
end

function Hud.Toggle()
	local effective = (pendingHudState ~= nil) and pendingHudState or Core.hudShown
	Hud.SetShown(not effective)
end

function Hud.ToggleBackground()
	local opts = Core.GetOptions()
	if opts.bgFade >= 95 then
		opts.bgFade = 55
	elseif opts.bgFade >= 40 then
		opts.bgFade = 0
	else
		opts.bgFade = 100
	end
	Hud.ApplyLayout()
	if ns.Options and ns.Options.NotifyAll then
		ns.Options.NotifyAll()
	end
	Core.Print(string.format(L["HUD_BG_FADE_MSG"], opts.bgFade))
end

function Hud.ToggleDragMode()
	local opts = Core.GetOptions()
	opts.dragUnlocked = not opts.dragUnlocked
	if opts.dragUnlocked and not Core.hudShown then
		Hud.SetShown(true)
	else
		Hud.ApplyLayout()
	end
	if ns.Options and ns.Options.NotifyAll then
		ns.Options.NotifyAll()
	end
	Core.Print(opts.dragUnlocked and L["HUD_DRAG_UNLOCKED_MSG"] or L["HUD_DRAG_LOCKED_MSG"])
end

function Hud.CenterPosition()
	local opts = Core.GetOptions()
	opts.offsetX = 0
	opts.offsetY = 0
	Hud.ApplyLayout()
	if ns.Options and ns.Options.NotifyPosition then
		ns.Options.NotifyPosition()
	end
	Core.Print(L["HUD_CENTERED_MSG"])
end

function Hud.OnRegenEnabled()
	if pendingHudState ~= nil then
		local nextState = pendingHudState
		pendingHudState = nil
		Hud.SetShown(nextState, true)
	end
	if pendingLayoutApply and Core.hudShown then
		pendingLayoutApply = false
		Hud.ApplyLayout()
	else
		pendingLayoutApply = false
	end
	if pendingRotateRestore ~= nil and (not Core.hudShown) and type(SetCVar) == "function" then
		local val = pendingRotateRestore
		pendingRotateRestore = nil
		if GetCVar("rotateMinimap") ~= val then
			pcall(SetCVar, "rotateMinimap", val)
		end
	end
end

function Hud.ResetInstanceSuspension()
	suspendedByInstance = false
end

function Hud.CheckInstanceState()
	local opts = Core.GetOptions()
	if not opts.hideInInstance then
		suspendedByInstance = false
		return
	end
	local inInst = IsInInstance and select(1, IsInInstance()) or false
	if inInst and Core.hudShown then
		Hud.SetShown(false, true)
		suspendedByInstance = true
	elseif (not inInst) and suspendedByInstance then
		suspendedByInstance = false
		Hud.SetShown(true, true)
	end
end
