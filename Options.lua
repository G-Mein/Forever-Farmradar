local _, ns = ...
local L = ns.L

local Core = ns.Core
local Sources = ns.Sources

local Options = {}
ns.Options = Options

local registeredVars = {}
local trackingVars = {}

local function NotifySetting(varName)
	if varName and Settings and Settings.NotifyUpdate then
		pcall(Settings.NotifyUpdate, varName)
	end
end

local function NotifySettingNextFrame(varName)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			NotifySetting(varName)
		end)
	else
		NotifySetting(varName)
	end
end

local function AddSectionHeader(layout, title)
	if layout and CreateSettingsListSectionHeaderInitializer then
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
	end
end

local function AddButtonRow(layout, label, buttonText, onClick, tooltip)
	if layout and CreateSettingsButtonInitializer then
		-- 5. Argument zwingend false: verhindert Taint in Blizzards Optionssuche.
		layout:AddInitializer(CreateSettingsButtonInitializer(label, buttonText, onClick, tooltip, false))
	end
end

local function RegisterBool(category, varName, optKey, label, tooltip, onAfterSet)
	local opts = Core.GetOptions()
	local defaultVal = ns.DEFAULTS[optKey] and true or false
	local setting = Settings.RegisterProxySetting(
		category,
		varName,
		Settings.VarType.Boolean,
		label,
		defaultVal,
		function()
			return opts[optKey] == true
		end,
		function(val)
			opts[optKey] = val and true or false
			if onAfterSet then
				onAfterSet(opts[optKey])
			end
		end
	)
	Settings.CreateCheckbox(category, setting, tooltip)
	registeredVars[#registeredVars + 1] = varName
end

local function RegisterSlider(category, varName, optKey, label, minVal, maxVal, step, formatter, tooltip, onAfterSet)
	local opts = Core.GetOptions()
	local defaultVal = ns.DEFAULTS[optKey]
	local bounds = ns.OPTION_BOUNDS[optKey]
	local lo = (bounds and bounds[1]) or minVal
	local hi = (bounds and bounds[2]) or maxVal
	local setting = Settings.RegisterProxySetting(
		category,
		varName,
		Settings.VarType.Number,
		label,
		defaultVal,
		function()
			return tonumber(opts[optKey]) or defaultVal
		end,
		function(val)
			local num = tonumber(val) or defaultVal
			opts[optKey] = Core.Clamp(num, lo, hi)
			if onAfterSet then
				onAfterSet(opts[optKey])
			end
		end
	)
	local sliderOpts = Settings.CreateSliderOptions(lo, hi, step)
	if formatter and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
		sliderOpts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)
	end
	Settings.CreateSlider(category, setting, sliderOpts, tooltip)
	registeredVars[#registeredVars + 1] = varName
end

local function ApplyHudChange()
	if ns.Hud and ns.Hud.ApplyLayout then
		ns.Hud.ApplyLayout()
	end
end

local function ApplyOverlayChange()
	if ns.Overlay and ns.Overlay.ForceRefresh then
		ns.Overlay.ForceRefresh()
	end
end

function Options.Init()
	if Options.initialized then
		return
	end
	if not (
		Settings
		and Settings.RegisterVerticalLayoutCategory
		and Settings.RegisterAddOnCategory
		and Settings.RegisterProxySetting
		and Settings.CreateCheckbox
		and Settings.CreateSlider
		and Settings.CreateSliderOptions
	) then
		return
	end

	local mainCat, mainLayout = Settings.RegisterVerticalLayoutCategory("Forever Farmradar")
	Options.mainCategory = mainCat

	-- Hauptseite: Schnellsteuerung
	AddSectionHeader(mainLayout, L["OPT_SEC_QUICK"])

	local hudSetting = Settings.RegisterProxySetting(
		mainCat,
		"FOREVERFARMRADAR_OPT_HUD_ACTIVE",
		Settings.VarType.Boolean,
		L["OPT_HUD_ACTIVE"],
		false,
		function()
			return Core.hudShown == true
		end,
		function(val)
			if ns.Hud and ns.Hud.SetShown then
				ns.Hud.SetShown(val)
			end
			if Core.hudShown ~= (val and true or false) then
				NotifySettingNextFrame("FOREVERFARMRADAR_OPT_HUD_ACTIVE")
			end
		end
	)
	Settings.CreateCheckbox(
		mainCat,
		hudSetting,
		L["OPT_HUD_ACTIVE_TIP"]
	)
	registeredVars[#registeredVars + 1] = "FOREVERFARMRADAR_OPT_HUD_ACTIVE"

	AddButtonRow(
		mainLayout,
		L["OPT_QUICK_TOGGLE"],
		L["OPT_QUICK_TOGGLE_BTN"],
		function()
			if ns.Hud and ns.Hud.Toggle then
				ns.Hud.Toggle()
			end
		end,
		L["OPT_QUICK_TOGGLE_TIP"]
	)

	RegisterBool(
		mainCat,
		"FOREVERFARMRADAR_OPT_DRAG_UNLOCKED",
		"dragUnlocked",
		L["OPT_DRAG_UNLOCKED"],
		L["OPT_DRAG_UNLOCKED_TIP"],
		function(enabled)
			if enabled and not Core.hudShown and ns.Hud and ns.Hud.SetShown then
				ns.Hud.SetShown(true)
			else
				ApplyHudChange()
			end
		end
	)

	AddButtonRow(
		mainLayout,
		L["OPT_CENTER_POS"],
		L["OPT_CENTER_POS_BTN"],
		function()
			if ns.Hud and ns.Hud.CenterPosition then
				ns.Hud.CenterPosition()
			end
		end,
		L["OPT_CENTER_POS_TIP"]
	)

	AddButtonRow(
		mainLayout,
		L["OPT_BG_TOGGLE"],
		L["OPT_BG_TOGGLE_BTN"],
		function()
			if ns.Hud and ns.Hud.ToggleBackground then
				ns.Hud.ToggleBackground()
			end
		end,
		L["OPT_BG_TOGGLE_TIP"]
	)

	AddSectionHeader(mainLayout, L["OPT_SEC_CONTROLS"])

	RegisterBool(
		mainCat,
		"FOREVERFARMRADAR_OPT_SHOW_MINIMAP_BTN",
		"showMinimapButton",
		L["OPT_MINIMAP_BTN"],
		L["OPT_MINIMAP_BTN_TIP"],
		function()
			if ns.Minimap and ns.Minimap.Refresh then
				ns.Minimap.Refresh()
			end
		end
	)

	RegisterBool(
		mainCat,
		"FOREVERFARMRADAR_OPT_SHOW_CONTROL_BAR",
		"showControlBar",
		L["OPT_CONTROL_BAR"],
		L["OPT_CONTROL_BAR_TIP"],
		ApplyHudChange
	)

	AddButtonRow(
		mainLayout,
		L["OPT_STATUS_ROW"],
		L["OPT_STATUS_BTN"],
		function()
			Core.PrintStatus()
		end,
		L["OPT_STATUS_TIP"]
	)

	AddButtonRow(
		mainLayout,
		L["OPT_RESET_ROW"],
		L["OPT_RESET_BTN"],
		function()
			Core.ResetOptions()
		end,
		L["OPT_RESET_TIP"]
	)

	Settings.RegisterAddOnCategory(mainCat)

	-- Unterkategorien
	if Settings.RegisterVerticalLayoutSubcategory then
		-- 1. HUD & Darstellung
		local hudCat, hudLayout = Settings.RegisterVerticalLayoutSubcategory(mainCat, L["OPT_SUB_HUD"])
		Options.hudCategory = hudCat

		AddSectionHeader(hudLayout, L["OPT_SEC_SIZE_ALPHA"])
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_HUD_SIZE", "hudSize", L["OPT_HUD_SIZE"],
			160, 900, 10, function(v) return string.format("%d px", v) end,
			L["OPT_HUD_SIZE_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_HUD_ALPHA", "hudAlpha", L["OPT_HUD_ALPHA"],
			15, 100, 5, function(v) return string.format("%d%%", v) end,
			L["OPT_HUD_ALPHA_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_DOT_SCALE", "dotScale", L["OPT_DOT_SCALE"],
			1.0, 2.4, 0.05, function(v) return string.format("%.2fx", v) end,
			L["OPT_DOT_SCALE_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_BG_FADE", "bgFade", L["OPT_BG_FADE"],
			0, 100, 5, function(v) return string.format("%d%%", v) end,
			L["OPT_BG_FADE_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_DISC_ALPHA", "backdropAlpha", L["OPT_DISC_ALPHA"],
			0, 85, 5, function(v) return string.format("%d%%", v) end,
			L["OPT_DISC_ALPHA_TIP"],
			ApplyHudChange
		)

		AddSectionHeader(hudLayout, L["OPT_SEC_POS"])
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_OFFSET_X", "offsetX", L["OPT_OFFSET_X"],
			-2500, 2500, 10, function(v) return string.format("%d px", v) end,
			L["OPT_OFFSET_X_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_OFFSET_Y", "offsetY", L["OPT_OFFSET_Y"],
			-1500, 1500, 10, function(v) return string.format("%d px", v) end,
			L["OPT_OFFSET_Y_TIP"],
			ApplyHudChange
		)

		AddSectionHeader(hudLayout, L["OPT_SEC_GUIDES"])
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_SHOW_RINGS", "showRings", L["OPT_SHOW_RINGS"],
			L["OPT_SHOW_RINGS_TIP"],
			ApplyHudChange
		)
		RegisterSlider(
			hudCat, "FOREVERFARMRADAR_OPT_RING_COUNT", "ringCount", L["OPT_RING_COUNT"],
			1, 3, 1, function(v) return string.format("%d", v) end,
			L["OPT_RING_COUNT_TIP"],
			ApplyHudChange
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_SHOW_COMPASS", "showCompass", L["OPT_SHOW_COMPASS"],
			L["OPT_SHOW_COMPASS_TIP"],
			ApplyHudChange
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_SHOW_CROSSHAIR", "showCrosshair", L["OPT_SHOW_CROSSHAIR"],
			L["OPT_SHOW_CROSSHAIR_TIP"],
			ApplyHudChange
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_AUTO_ROTATE", "autoRotate", L["OPT_AUTO_ROTATE"],
			L["OPT_AUTO_ROTATE_TIP"],
			ApplyHudChange
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_CLICK_THROUGH", "clickThrough", L["OPT_CLICK_THROUGH"],
			L["OPT_CLICK_THROUGH_TIP"],
			ApplyHudChange
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_HIDE_INSTANCE", "hideInInstance", L["OPT_HIDE_INSTANCE"],
			L["OPT_HIDE_INSTANCE_TIP"],
			function()
				if ns.Hud and ns.Hud.CheckInstanceState then
					ns.Hud.CheckInstanceState()
				end
			end
		)
		RegisterBool(
			hudCat, "FOREVERFARMRADAR_OPT_RESTORE_LOGIN", "restoreOnLogin", L["OPT_RESTORE_LOGIN"],
			L["OPT_RESTORE_LOGIN_TIP"],
			nil
		)

		-- 2. Radar-Filter & Pins
		local filterCat, filterLayout = Settings.RegisterVerticalLayoutSubcategory(mainCat, L["OPT_SUB_FILTERS"])
		Options.filterCategory = filterCat

		AddSectionHeader(filterLayout, L["OPT_SEC_OVERLAY"])
		RegisterSlider(
			filterCat, "FOREVERFARMRADAR_OPT_PIN_SCALE", "pinScale", L["OPT_PIN_SCALE"],
			0.6, 1.8, 0.1, function(v) return string.format("%.1fx", v) end,
			L["OPT_PIN_SCALE_TIP"],
			ApplyOverlayChange
		)
		RegisterSlider(
			filterCat, "FOREVERFARMRADAR_OPT_PIN_ALPHA", "pinAlpha", L["OPT_PIN_ALPHA"],
			20, 100, 5, function(v) return string.format("%d%%", v) end,
			L["OPT_PIN_ALPHA_TIP"],
			ApplyOverlayChange
		)

		AddSectionHeader(filterLayout, L["OPT_SEC_QUESTS"])
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_QUEST_ITEMS", "showQuestItems", L["OPT_QUEST_ITEMS"],
			L["OPT_QUEST_ITEMS_TIP"],
			ApplyOverlayChange
		)
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_QUEST_OBJ", "showQuestObjectives", L["OPT_QUEST_OBJ"],
			L["OPT_QUEST_OBJ_TIP"],
			ApplyOverlayChange
		)

		AddSectionHeader(filterLayout, L["OPT_SEC_SKINNING"])
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_SKIN_CORPSES", "showSkinningCorpses", L["OPT_SKIN_CORPSES"],
			L["OPT_SKIN_CORPSES_TIP"],
			ApplyOverlayChange
		)
		RegisterSlider(
			filterCat, "FOREVERFARMRADAR_OPT_SKIN_DURATION", "skinningCorpseDuration", L["OPT_SKIN_DURATION"],
			60, 300, 15, function(v) return string.format("%ds", v) end,
			L["OPT_SKIN_DURATION_TIP"],
			nil
		)
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_SKIN_LEARNED", "showLearnedSkinning", L["OPT_SKIN_LEARNED"],
			L["OPT_SKIN_LEARNED_TIP"],
			ApplyOverlayChange
		)
		AddButtonRow(
			filterLayout,
			L["OPT_SKIN_CLEAR"],
			L["OPT_SKIN_CLEAR_BTN"],
			function()
				Sources.ClearAllSkinningCorpses()
				ApplyOverlayChange()
				Core.Print(L["OPT_SKIN_CLEARED_MSG"])
			end,
			L["OPT_SKIN_CLEAR_TIP"]
		)

		AddSectionHeader(filterLayout, L["OPT_SEC_GATHER"])
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_HERB_SPAWNS", "showHerbSpawns", L["OPT_HERB_SPAWNS"],
			L["OPT_HERB_SPAWNS_TIP"],
			ApplyOverlayChange
		)
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_ORE_SPAWNS", "showOreSpawns", L["OPT_ORE_SPAWNS"],
			L["OPT_ORE_SPAWNS_TIP"],
			ApplyOverlayChange
		)
		RegisterSlider(
			filterCat, "FOREVERFARMRADAR_OPT_GATHER_CD", "gatherCooldown", L["OPT_GATHER_CD"],
			60, 600, 30, function(v) return string.format("%ds", v) end,
			L["OPT_GATHER_CD_TIP"],
			nil
		)

		AddSectionHeader(filterLayout, L["OPT_SEC_SERVICES"])
		RegisterBool(
			filterCat, "FOREVERFARMRADAR_OPT_HIGHLIGHT_SERVICES", "highlightActiveServices", L["OPT_HIGHLIGHT_SERVICES"],
			L["OPT_HIGHLIGHT_SERVICES_TIP"],
			ApplyOverlayChange
		)

		-- 3. Minimap-Tracking (Live-Sync)
		local trackCat, trackLayout = Settings.RegisterVerticalLayoutSubcategory(mainCat, L["OPT_SUB_TRACKING"])
		Options.trackingCategory = trackCat

		AddSectionHeader(trackLayout, L["OPT_SEC_TRACK_SYNC"])
		for _, def in ipairs(ns.SERVICE_TRACKING) do
			local varName = "FOREVERFARMRADAR_TRACK_" .. def.key
			local setting = Settings.RegisterProxySetting(
				trackCat,
				varName,
				Settings.VarType.Boolean,
				def.label,
				false,
				function()
					return Sources.IsServiceTrackingActive(def.key)
				end,
				function(val)
					local changed = Sources.SetTrackingActive(def.key, val)
					if not changed then
						NotifySettingNextFrame(varName)
					else
						ApplyOverlayChange()
					end
				end
			)
			Settings.CreateCheckbox(
				trackCat,
				setting,
				string.format(L["OPT_TRACK_ITEM_TIP"], def.label)
			)
			trackingVars[#trackingVars + 1] = varName
		end

		AddButtonRow(
			trackLayout,
			L["OPT_TRACK_REFRESH"],
			L["OPT_TRACK_REFRESH_BTN"],
			function()
				Sources.RefreshTracking()
				Options.NotifyTracking()
				Core.Print(L["OPT_TRACK_REFRESHED_MSG"])
			end,
			L["OPT_TRACK_REFRESH_TIP"]
		)
	end

	Options.initialized = true
end

function Options.NotifyHUDState()
	NotifySetting("FOREVERFARMRADAR_OPT_HUD_ACTIVE")
	NotifySetting("FOREVERFARMRADAR_OPT_DRAG_UNLOCKED")
end

function Options.NotifyPosition()
	NotifySetting("FOREVERFARMRADAR_OPT_OFFSET_X")
	NotifySetting("FOREVERFARMRADAR_OPT_OFFSET_Y")
	NotifySetting("FOREVERFARMRADAR_OPT_HUD_SIZE")
	NotifySetting("FOREVERFARMRADAR_OPT_DRAG_UNLOCKED")
end

function Options.NotifyTracking()
	for _, varName in ipairs(trackingVars) do
		NotifySetting(varName)
	end
end

function Options.NotifyAll()
	for _, varName in ipairs(registeredVars) do
		NotifySetting(varName)
	end
	Options.NotifyTracking()
end

function Options.OpenCategory(cat)
	if InCombatLockdown and InCombatLockdown() then
		Core.Print(L["OPT_COMBAT_OPEN_ERR"], true)
		return
	end
	local target = cat or Options.mainCategory
	if not (target and Settings and Settings.OpenToCategory) then
		Core.Print(L["OPT_SETTINGS_UNAVAILABLE"], true)
		return
	end
	local id = target:GetID()
	pcall(Settings.OpenToCategory, id)
	pcall(Settings.OpenToCategory, id)
end

function Options.Open()
	Options.OpenCategory(Options.mainCategory)
end
