local ADDON_NAME, ns = ...
local L = ns.L

local Core = ns.Core
local Sources = ns.Sources
local Hud = ns.Hud
local Overlay = ns.Overlay
local Options = ns.Options
local MinimapMod = ns.Minimap

local loginRestoreApplied = false

-- Globale Keybind-Einstiegspunkte fuer Bindings.xml
function ForeverFarmradar_ToggleHUD()
	Hud.Toggle()
end

function ForeverFarmradar_ToggleBackground()
	Hud.ToggleBackground()
end

function ForeverFarmradar_ToggleDragMode()
	Hud.ToggleDragMode()
end

function ForeverFarmradar_OpenOptions()
	Options.Open()
end

local function PrintHelp()
	Core.Print(L["HELP_HEADER"])
	Core.Print(L["HELP_TOGGLE"])
	Core.Print(L["HELP_CONFIG"])
	Core.Print(L["HELP_BG"])
	Core.Print(L["HELP_ALPHA"])
	Core.Print(L["HELP_SCALE"])
	Core.Print(L["HELP_SIZE"])
	Core.Print(L["HELP_MOVE"])
	Core.Print(L["HELP_CENTER"])
	Core.Print(L["HELP_STATUS"])
	Core.Print(L["HELP_RESET"])
end

local function HandleSlashCommand(input)
	local text = tostring(input or ""):match("^%s*(.-)%s*$")
	if text == "" or string.lower(text) == "toggle" then
		Hud.Toggle()
		return
	end

	local cmd, rest = text:match("^(%S+)%s*(.-)%s*$")
	cmd = string.lower(cmd or "")

	if cmd == "config" or cmd == "options" or cmd == "opt" then
		Options.Open()
	elseif cmd == "bg" or cmd == "fade" then
		if rest ~= "" then
			local num = Core.SafeNumber(rest)
			if num then
				Core.GetOptions().bgFade = Core.Clamp(math.floor(num + 0.5), ns.OPTION_BOUNDS.bgFade[1], ns.OPTION_BOUNDS.bgFade[2])
				Hud.ApplyLayout()
				Options.NotifyAll()
				Core.Print(string.format(L["SLASH_BG_SET"], Core.GetOptions().bgFade))
				return
			end
		end
		Hud.ToggleBackground()
	elseif cmd == "alpha" or cmd == "transparenz" or cmd == "opacity" then
		local num = Core.SafeNumber(rest)
		if num then
			Core.GetOptions().hudAlpha = Core.Clamp(math.floor(num + 0.5), ns.OPTION_BOUNDS.hudAlpha[1], ns.OPTION_BOUNDS.hudAlpha[2])
			Hud.ApplyLayout()
			Options.NotifyAll()
			Core.Print(string.format(L["SLASH_ALPHA_SET"], Core.GetOptions().hudAlpha))
		else
			Core.Print(L["SLASH_ALPHA_USAGE"], true)
		end
	elseif cmd == "scale" then
		local num = Core.SafeNumber(rest)
		if num then
			Core.GetOptions().dotScale = Core.Clamp(num, ns.OPTION_BOUNDS.dotScale[1], ns.OPTION_BOUNDS.dotScale[2])
			Hud.ApplyLayout()
			Options.NotifyAll()
			Core.Print(string.format(L["SLASH_SCALE_SET"], Core.GetOptions().dotScale))
		else
			Core.Print(L["SLASH_SCALE_USAGE"], true)
		end
	elseif cmd == "size" then
		local num = Core.SafeNumber(rest)
		if num then
			Core.GetOptions().hudSize = Core.Clamp(math.floor(num + 0.5), ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
			Hud.ApplyLayout()
			Options.NotifyAll()
			Core.Print(string.format(L["SLASH_SIZE_SET"], Core.GetOptions().hudSize))
		else
			Core.Print(L["SLASH_SIZE_USAGE"], true)
		end
	elseif cmd == "move" or cmd == "drag" or cmd == "lock" then
		Hud.ToggleDragMode()
	elseif cmd == "center" or cmd == "mitte" then
		Hud.CenterPosition()
	elseif cmd == "status" then
		Core.PrintStatus()
	elseif cmd == "reset" then
		Core.ResetOptions()
	else
		PrintHelp()
	end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

local optionalEvents = {
	"MINIMAP_UPDATE_TRACKING",
	"MINIMAP_UPDATE_ZOOM",
	"ZONE_CHANGED_NEW_AREA",
	"ZONE_CHANGED_INDOORS",
	"SKILL_LINES_CHANGED",
	"SPELLS_CHANGED",
	"LEARNED_SPELL_IN_TAB",
	"QUEST_LOG_UPDATE",
	"LOOT_OPENED",
	"LOOT_READY",
	"LOOT_CLOSED",
	"PLAYER_TARGET_CHANGED",
	"UPDATE_MOUSEOVER_UNIT",
	"UNIT_SPELLCAST_SENT",
	"UNIT_SPELLCAST_SUCCEEDED",
	"UI_SCALE_CHANGED",
	"DISPLAY_SIZE_CHANGED",
}
for _, ev in ipairs(optionalEvents) do
	pcall(eventFrame.RegisterEvent, eventFrame, ev)
end

eventFrame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
	if event == "ADDON_LOADED" then
		if arg1 == ADDON_NAME then
			self:UnregisterEvent("ADDON_LOADED")
			Core.InitDB()
			MinimapMod.Init()

			SLASH_FOREVERFARMRADAR1 = "/ffr"
			SLASH_FOREVERFARMRADAR2 = "/foreverfarmradar"
			SlashCmdList["FOREVERFARMRADAR"] = HandleSlashCommand
		end
	elseif event == "PLAYER_LOGIN" then
		Sources.InitZoneMaps()
		Sources.RefreshProfessions()
		Sources.RefreshTracking()
		Options.Init()
		MinimapMod.Init()
		MinimapMod.UpdatePosition()
	elseif event == "PLAYER_ENTERING_WORLD" then
		Sources.RefreshProfessions()
		Sources.RefreshTracking()
		Sources.InvalidateQuestCache()
		MinimapMod.UpdatePosition()
		if not loginRestoreApplied then
			loginRestoreApplied = true
			local opts = Core.GetOptions()
			if opts.restoreOnLogin and opts.hudActive then
				local hasEqol = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("EnhanceQoL")
				if hasEqol and C_Timer and C_Timer.After then
					C_Timer.After(2.5, function()
						local curOpts = Core.GetOptions()
						if curOpts.restoreOnLogin and curOpts.hudActive and not Core.hudShown then
							Hud.SetShown(true, true)
						end
					end)
				else
					Hud.SetShown(true, true)
				end
			end
		end
		Hud.CheckInstanceState()
		Overlay.ForceRefresh()
		Options.NotifyTracking()
	elseif event == "PLAYER_REGEN_ENABLED" then
		Hud.OnRegenEnabled()
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		if Core.hudShown then
			Hud.ApplyLayout()
		end
	elseif event == "MINIMAP_UPDATE_TRACKING" then
		Sources.RefreshTracking()
		Overlay.ForceRefresh()
		Options.NotifyTracking()
	elseif event == "MINIMAP_UPDATE_ZOOM" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED_INDOORS" then
		Sources.InvalidateQuestCache()
		Overlay.ForceRefresh()
	elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
		Sources.RefreshProfessions()
		Overlay.ForceRefresh()
	elseif event == "QUEST_LOG_UPDATE" then
		Sources.InvalidateQuestCache()
		Overlay.ForceRefresh()
	elseif event == "PLAYER_TARGET_CHANGED" then
		Sources.ObserveUnit("target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		Sources.ObserveUnit("mouseover")
	elseif event == "LOOT_OPENED" or event == "LOOT_READY" or event == "LOOT_CLOSED" then
		Sources.OnLootEvent(event)
		if event ~= "LOOT_CLOSED" then
			Overlay.ForceRefresh()
		end
	elseif event == "UNIT_SPELLCAST_SENT" then
		Sources.OnSpellCastSent(arg1, arg2, arg3, arg4)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if Sources.OnSpellCastSucceeded(arg1, arg2, arg3) and Core.hudShown then
			Overlay.ForceRefresh()
		end
	end
end)
