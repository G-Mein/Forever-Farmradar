local ADDON_NAME, ns = ...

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
	Core.Print("Befehle: /ffr (oder /foreverfarmradar, /fr3d, /farmradar)")
	Core.Print("  /ffr                -> Radar-HUD ein-/ausschalten")
	Core.Print("  /ffr config         -> Einstellungen öffnen")
	Core.Print("  /ffr bg [0..100]    -> Minimap-Hintergrund umschalten oder % Ausblendung setzen")
	Core.Print("  /ffr alpha <15-100> -> Gesamt-Deckkraft / Transparenz des Radars setzen")
	Core.Print("  /ffr scale <1-2.4>  -> Dot-Größe setzen (z.B. /ffr scale 1.6)")
	Core.Print("  /ffr size <160-900> -> Radar-Durchmesser in Pixeln setzen")
	Core.Print("  /ffr move           -> Position & Größe entsperren/sperren")
	Core.Print("  /ffr center         -> Radar wieder mittig um Charakter zentrieren")
	Core.Print("  /ffr status         -> Status und erkannte Berufe/Tracking anzeigen")
	Core.Print("  /ffr reset          -> Einstellungen zurücksetzen")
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
				Core.Print("Minimap-Hintergrund-Ausblendung auf " .. tostring(Core.GetOptions().bgFade) .. "% gesetzt.")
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
			Core.Print("Radar-Deckkraft auf " .. tostring(Core.GetOptions().hudAlpha) .. "% gesetzt.")
		else
			Core.Print("Verwendung: /ffr alpha 15 bis 100", true)
		end
	elseif cmd == "scale" then
		local num = Core.SafeNumber(rest)
		if num then
			Core.GetOptions().dotScale = Core.Clamp(num, ns.OPTION_BOUNDS.dotScale[1], ns.OPTION_BOUNDS.dotScale[2])
			Hud.ApplyLayout()
			Options.NotifyAll()
			Core.Print(string.format("Dot-Scale auf %.2fx gesetzt.", Core.GetOptions().dotScale))
		else
			Core.Print("Verwendung: /ffr scale 1.0 bis 2.4", true)
		end
	elseif cmd == "size" then
		local num = Core.SafeNumber(rest)
		if num then
			Core.GetOptions().hudSize = Core.Clamp(math.floor(num + 0.5), ns.OPTION_BOUNDS.hudSize[1], ns.OPTION_BOUNDS.hudSize[2])
			Hud.ApplyLayout()
			Options.NotifyAll()
			Core.Print("Radar-Größe auf " .. tostring(Core.GetOptions().hudSize) .. " px gesetzt.")
		else
			Core.Print("Verwendung: /ffr size 160 bis 900", true)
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

			SLASH_FOREVERFARMRADAR1 = "/ffr"
			SLASH_FOREVERFARMRADAR2 = "/foreverfarmradar"
			SLASH_FOREVERFARMRADAR3 = "/farmradar"
			SLASH_FOREVERFARMRADAR4 = "/fr3d"
			SLASH_FOREVERFARMRADAR5 = "/farmradar3d"
			SlashCmdList["FOREVERFARMRADAR"] = HandleSlashCommand
		end
	elseif event == "PLAYER_LOGIN" then
		Sources.InitZoneMaps()
		Sources.RefreshProfessions()
		Sources.RefreshTracking()
		Options.Init()
		MinimapMod.Init()
	elseif event == "PLAYER_ENTERING_WORLD" then
		Sources.RefreshProfessions()
		Sources.RefreshTracking()
		Sources.InvalidateQuestCache()
		MinimapMod.UpdatePosition()
		if not loginRestoreApplied then
			loginRestoreApplied = true
			local opts = Core.GetOptions()
			if opts.restoreOnLogin and opts.hudActive then
				Hud.SetShown(true, true)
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
