-------------------------------------------------
-- Main Menu
-------------------------------------------------
include( "MPGameDefaults" );
include( "Lekmod_version.lua" );

-------------------------------------------------
-- Script Body
-------------------------------------------------
local bHideUITest = true;
local bHideGridExamples = true;
local bHideLoadGame = true;
local bHidePreGame = true;
local fTime = 0;
local i1, i2 = string.find( UI.GetVersionInfo(), " " );
versionNumber = string.sub(UI.GetVersionInfo(), 1, i2-1);
Controls.VersionNumber:SetText(versionNumber);

-------------------------------------------------
-- Lekmod version status (Network.HttpRequest on FrontEnd)
-------------------------------------------------
local g_LekmodDownloadUrl = nil;
local g_LekmodVersionCheckActive = false;

local function LookupOrFallback(key, fallback)
	local text = Locale.Lookup(key);
	if text == nil or text == "" or text == key then
		return fallback;
	end
	return text;
end

-- LEKMOD (2026-11-28): the version button fits its text, so the Changelog link sits right next to it
local LEKMOD_CHANGELOG_URL = "http://brunotho.github.io/Lekmod-Scion/index.html";
function LekmodFitVersionRow()
	if Controls.LekmodVersionRow == nil then
		return;
	end
	Controls.LekmodVersionButton:SetSizeX( Controls.LekmodVersionLabel:GetSizeX() + 10 );
	Controls.LekmodVersionRow:CalculateSize();
	Controls.LekmodVersionRow:ReprocessAnchoring();
end
if Controls.LekmodChangelogLink ~= nil then
	Controls.LekmodChangelogLink:RegisterCallback( Mouse.eLClick, function()
		LekmodVersion.OpenDownload( LEKMOD_CHANGELOG_URL );
	end );
end

local function ApplyLekmodVersionInfo(info)
	LekmodApplyVersionInfoText(info);
	LekmodFitVersionRow();
end
function LekmodApplyVersionInfoText(info)
	if Controls.LekmodVersionLabel == nil then
		return;
	end

	local localVersion = (info and info.Local) or LekmodVersion.GetLocal() or "unknown";
	g_LekmodDownloadUrl = info and info.DownloadUrl or nil;

	if info ~= nil and info.Success and info.IsNewer then
		local label = Locale.ConvertTextKey("TXT_KEY_LEKMOD_MENU_VERSION_OUTDATED", localVersion, info.Latest);
		if label == "TXT_KEY_LEKMOD_MENU_VERSION_OUTDATED" then
			label = "Running Lekmod Scion " .. localVersion .. " - Newer version detected (" .. tostring(info.Latest) .. ") [CLICK TO DOWNLOAD]";
		end
		Controls.LekmodVersionLabel:SetText(label);
		local tip = LookupOrFallback("TXT_KEY_LEKMOD_MENU_VERSION_TT_OUTDATED", "A newer Lekmod build is available. Click to download.");
		Controls.LekmodVersionButton:SetToolTipString("");	-- no hover text (user, 2026-11-28)
	elseif info ~= nil and info.Success then
		local label = Locale.ConvertTextKey("TXT_KEY_LEKMOD_MENU_VERSION_UPTODATE", localVersion);
		if label == "TXT_KEY_LEKMOD_MENU_VERSION_UPTODATE" then
			label = "Running Lekmod Scion " .. localVersion .. " - Up to date!";
		end
		Controls.LekmodVersionLabel:SetText(label);
		local tip = LookupOrFallback("TXT_KEY_LEKMOD_MENU_VERSION_TT_UPTODATE", "Your Lekmod install matches the latest installer version.");
		Controls.LekmodVersionButton:SetToolTipString("");	-- no hover text (user, 2026-11-28)
		g_LekmodDownloadUrl = nil;
	else
		local err = tostring((info and info.Error) or "unreachable");
		local label = Locale.ConvertTextKey("TXT_KEY_LEKMOD_MENU_VERSION_UNREACHABLE", localVersion);
		if label == "TXT_KEY_LEKMOD_MENU_VERSION_UNREACHABLE" then
			label = "Running Lekmod Scion " .. localVersion .. " - Cannot reach update server";
		end
		Controls.LekmodVersionLabel:SetText(label);
		local tip = LookupOrFallback("TXT_KEY_LEKMOD_MENU_VERSION_TT_UNREACHABLE", "Could not reach the online version list. Check your internet connection.");
		tip = tip .. " [" .. err .. "]";
		Controls.LekmodVersionButton:SetToolTipString("");	-- no hover text (user, 2026-11-28)
		g_LekmodDownloadUrl = nil;
	end
end

local function FinishLekmodVersionCheck(info)
	g_LekmodVersionCheckActive = false;
	ContextPtr:ClearUpdate();
	ApplyLekmodVersionInfo(info);
end

local function BeginLekmodHttpVersionCheck()
	local req, urlIndex = LekmodVersion.StartHttpVersionsRequest(1);
	if req == nil then
		FinishLekmodVersionCheck(LekmodVersion.UnreachableResult("request-failed"));
		return;
	end

	local t1 = os.time();
	local tdelta = 0;
	local timeout = LekmodVersion.HTTP_TIMEOUT or 10;

	ContextPtr:SetUpdate(function()
		local t2 = os.time();
		if t2 - t1 > tdelta then
			tdelta = t2 - t1;
		end

		local finished = false;
		local okFinished, isFinished = pcall(function()
			return req.Finished();
		end);
		if okFinished and isFinished then
			finished = true;
		end

		if finished then
			local body = nil;
			pcall(function()
				body = req.PopReceivedData();
			end);
			if body ~= nil and body ~= "" then
				FinishLekmodVersionCheck(LekmodVersion.ResultFromVersionsBody(body, "http"));
				return;
			end

			-- First URL empty/failed: try jsDelivr once.
			if urlIndex == 1 then
				local req2, idx2 = LekmodVersion.StartHttpVersionsRequest(2);
				if req2 ~= nil then
					req = req2;
					urlIndex = idx2;
					t1 = os.time();
					tdelta = 0;
					return;
				end
			end

			FinishLekmodVersionCheck(LekmodVersion.UnreachableResult("no-connection"));
		elseif tdelta >= timeout then
			FinishLekmodVersionCheck(LekmodVersion.UnreachableResult("timeout"));
		end
	end);
end

local function UpdateLekmodVersionLabel()
	if Controls.LekmodVersionLabel == nil then
		return;
	end
	if g_LekmodVersionCheckActive then
		return;
	end

	local localVersion = LekmodVersion.GetLocal() or "unknown";
	Controls.LekmodVersionLabel:SetText(Locale.ConvertTextKey("TXT_KEY_LEKMOD_MENU_VERSION_CHECKING", localVersion));
	if Controls.LekmodVersionLabel:GetText() == "TXT_KEY_LEKMOD_MENU_VERSION_CHECKING" then
		Controls.LekmodVersionLabel:SetText("Running Lekmod Scion " .. localVersion .. " - Checking for updates...");
	end
	LekmodFitVersionRow();

	g_LekmodVersionCheckActive = true;

	if LekmodVersion.HasHttpRequest and LekmodVersion.HasHttpRequest() then
		BeginLekmodHttpVersionCheck();
	else
		FinishLekmodVersionCheck(LekmodVersion.UnreachableResult("no-http-api"));
	end
end

function OnLekmodVersionClicked()
	if g_LekmodDownloadUrl ~= nil then
		LekmodVersion.OpenDownload(g_LekmodDownloadUrl);
	end
end
if Controls.LekmodVersionButton ~= nil then
	Controls.LekmodVersionButton:RegisterCallback(Mouse.eLClick, OnLekmodVersionClicked);
end
UpdateLekmodVersionLabel();


-- LEKMOD (2026-11-27): Lekmap Scion ships in the mod's Maps folder. The DLL copies it into Assets\Maps\Lekmap Scion
-- when it loads (LEKMOD_BUNDLED_MAPS), after the game has already listed the map scripts, so a copy that changed
-- files (first install, update) only shows in the lobby after a restart. Asked once per main menu load.
-- Since 2026-11-29 (user) only when the lobby list is out of date: a new map file, a changed GetMapScriptInfo block
-- (name, options) or a removed listed map. Map code is read fresh from disk at map generation, so other changes need no restart.
local g_LekmodMapsNoticeShown = false;

-- LEKMOD (2026-11-27): tile recommendations are off by default. They use the base game's option (Options > Game >
-- "No tile recommendations"); this ticks it once per player. Who had them on in the old Lek Options switch keeps them on.
function LekmodTileRecommendationsDefault()
	local opts = Modding.OpenUserData( "Enhanced User Interface Options", 1 );
	if opts == nil or opts.GetValue( "LEK_TileRecsDefaultDone" ) == 1 then
		return;
	end
	opts.SetValue( "LEK_TileRecsDefaultDone", 1 );
	local bShow = opts.GetValue( "LEK_ShowTileRecommendations" ) == 1;
	if OptionsManager.IsNoTileRecommendations() == bShow then
		OptionsManager.SetNoTileRecommendations_Cached( not bShow );
		OptionsManager.CommitGameOptions();
	end
end
LekmodTileRecommendationsDefault();
function LekmodShowMapsNotice()
	if g_LekmodMapsNoticeShown then
		return;
	end
	g_LekmodMapsNoticeShown = true;
	-- (2026-11-27, user: only say something when something is wrong) the state as the game sees it:
	--  * the map list has no Lekmap Scion in Assets\Maps\Lekmap Scion (first install: not scanned yet, or copy failed) -> restart
	--  * the map list has Lekmap Scion in another folder (an old standalone download) -> name it, ask to delete it
	local row = GameInfo.Defines{ Name = "LEKMOD_MAPS_CHANGED" }();
	local iChanged = (row ~= nil and tonumber(row.Value)) or 0;
	local bListed = false;
	local oldFolders = {};
	for script in GameInfo.MapScripts() do
		local fileName = script.FileName or "";
		local lower = string.lower( fileName );
		if string.match( lower, "([^\\/]+)%.lua$" ) == "lekmapscion_fractalpangaea" then
			if string.find( lower, "maps[\\/]lekmap scion[\\/]" ) ~= nil then
				bListed = true;
			else
				table.insert( oldFolders, string.match( fileName, "^(.*)[\\/][^\\/]+$" ) or fileName );
			end
		end
	end
	local parts = {};
	-- (user, 2026-11-29) the game builds its map list (MapScripts, incl. GetMapScriptInfo) after the DLL copied the files:
	-- a changed file already shows its new name and options in the same launch (verified: the DB had the new lobby name).
	-- Only a map that isn't listed (first install) needs the restart; an old folder that is still listed after the DLL
	-- deleted its files (iChanged > 0) goes away with the restart too.
	if not bListed or (#oldFolders > 0 and iChanged > 0) then
		table.insert( parts, Locale.ConvertTextKey( "TXT_KEY_LEKMOD_MAPS_UPDATED" ) );
	end
	-- the DLL deletes old copies itself (LekmodRemoveOtherCopies); this only shows when that failed
	if #oldFolders > 0 and iChanged == 0 then
		table.insert( parts, Locale.ConvertTextKey( "TXT_KEY_LEKMOD_MAPS_OLD_FOLDER", table.concat( oldFolders, ", " ) ) );
	end
	print( "Lekmap Scion: " .. iChanged .. " map list changes this launch, listed: " .. tostring( bListed ) .. ", old folders: " .. #oldFolders );
	if #parts > 0 then
		Events.FrontEndPopup.CallImmediate( table.concat( parts, "[NEWLINE][NEWLINE]" ) );
	end
end

function ShowHideHandler( bIsHide, bIsInit )
    if( not bIsHide ) then
        Controls.Civ5Logo:SetTexture( "CivilzationV_Logo.dds" );

        UpdateLekmodVersionLabel();
        LekmodShowMapsNotice();
        if LekmodUpdateMultiplayerButtons ~= nil then
            LekmodUpdateMultiplayerButtons();
        end

        if (not ContextPtr:IsHotLoad()) then
			-- This is a catch all to ensure that mods are not activated at this point in the UI.
			-- Also, since certain maps and settings will only be available in either the modding or multiplayer
			-- screen, we want to ensure that "safe" settings are loaded that can be used for either SP, MP or Mods.
			-- Activating the DLC (there doesn't have to be any) will make sure no mods are active and all the user's
			-- purchased content is available
			UIManager:SetUICursor( 1 );
			Modding.ActivateDLC();
			PreGame.LoadPreGameSettings();
			UIManager:SetUICursor( 0 );
			
			-- Send out an event to continue on, as the ActivateDLC may have swapped out the UI	
			Events.SystemUpdateUI( SystemUpdateUIType.RestoreUI, "MainMenu" );
		end
    else
        Controls.Civ5Logo:UnloadTexture();
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );

-------------------------------------------------
-- StartGame Button Handler
-------------------------------------------------
function SinglePlayerClick()
	UIManager:QueuePopup( Controls.SinglePlayerScreen, PopupPriority.SinglePlayerScreen );
end
Controls.SinglePlayerButton:RegisterCallback( Mouse.eLClick, SinglePlayerClick );

-------------------------------------------------
-- Multiplayer Button Handler
-------------------------------------------------
function MultiplayerClick()
    UIManager:QueuePopup( Controls.MultiplayerSelectScreen, PopupPriority.MultiplayerSelectScreen );
end
Controls.MultiplayerButton:RegisterCallback( Mouse.eLClick, MultiplayerClick );

-- LEKMOD (2026-11-28, New Specs 21): New Multiplayer / Load Multiplayer run the multiplayer menu's own New Game /
-- Load Game buttons (MultiplayerSelect.lua opens itself and starts them, so the screens keep their usual parent).
function LekmodMainMenuNewMultiplayer()
	LuaEvents.LekmodMainMenuMultiplayer( "new" );
end
Controls.LekmodMPNewButton:RegisterCallback( Mouse.eLClick, LekmodMainMenuNewMultiplayer );
function LekmodMainMenuLoadMultiplayer()
	LuaEvents.LekmodMainMenuMultiplayer( "load" );
end
Controls.LekmodMPLoadButton:RegisterCallback( Mouse.eLClick, LekmodMainMenuLoadMultiplayer );
function LekmodUpdateMultiplayerButtons()
	local bSteam = Network.IsConnectedToSteam();
	Controls.LekmodMPNewButton:SetDisabled( not bSteam );
	Controls.LekmodMPLoadButton:SetDisabled( not bSteam );
	-- no hover text like the other main menu buttons (user, 2026-11-28), except why they are disabled
	local strTip = bSteam and "" or Locale.ConvertTextKey( "TXT_KEY_STEAM_CONNECTED_NO" );
	Controls.LekmodMPNewButton:SetToolTipString( strTip );
	Controls.LekmodMPLoadButton:SetToolTipString( strTip );
end


-------------------------------------------------
-- Mods button handler
-------------------------------------------------
function ModsButtonClick()
    UIManager:QueuePopup( Controls.ModsEULAScreen, PopupPriority.ModsEULAScreen );
end
Controls.ModsButton:RegisterCallback( Mouse.eLClick, ModsButtonClick );


-------------------------------------------------
-- Options Button Handler
-------------------------------------------------
function OptionsClick()
    UIManager:QueuePopup( Controls.OptionsMenu_FrontEnd, PopupPriority.OptionsMenu );
end
Controls.OptionsButton:RegisterCallback( Mouse.eLClick, OptionsClick );


-------------------------------------------------
-- Hall Of Fame Button Handler
-------------------------------------------------
function OtherClick()
    UIManager:QueuePopup( Controls.Other, PopupPriority.OtherMenu );
end
Controls.OtherButton:RegisterCallback( Mouse.eLClick, OtherClick );





-------------------------------------------------
-- Exit Button Handler
-------------------------------------------------
function OnExitGame()
	Events.UserRequestClose();
end
Controls.ExitButton:RegisterCallback( Mouse.eLClick, OnExitGame );


----------------------------------------------------------------        
----------------------------------------------------------------
Steam.SetOverlayNotificationPosition( "bottom_left" );

-------------------------------------------------
-- Event Handler: MultiplayerGameLaunched
-------------------------------------------------
function OnGameLaunched()
	UIManager:DequeuePopup( ContextPtr );
end
Events.MultiplayerGameLaunched.Add( OnGameLaunched );



-------------------------------------------------------------------------------
function OnSystemUpdateUI( type, tag  )
    if( type == SystemUpdateUIType.RestoreUI) then
		if (tag == "MainMenu") then
			-- Look for any cached invite
			UI:CheckForCommandLineInvitation();
			if (Network.IsDedicatedServer()) then
					ResetMultiplayerOptions(); 
			    UIManager:QueuePopup( ContextPtr:LookUpControl( "DedicatedServerScreen" ), PopupPriority.LobbyScreen );
			end
		elseif (tag == "StagingRoom") then
			if (UIManager:GetVisibleNamedContext("StagingRoom") == nil) then
				UIManager:QueuePopup( Controls.StagingRoomScreen, PopupPriority.StagingScreen );
			end
		elseif (tag == "ScenariosMenuReset") then			
			local pScenarioScreen = ContextPtr:LookUpControl( "SinglePlayerScreen/ScenariosScreen" );
			if (pScenarioScreen ~= nil) then
				if (pScenarioScreen:IsHidden()) then						
					UIManager:QueuePopup( pScenarioScreen, PopupPriority.GameSetupScreen );
				end
			end
		elseif (tag == "ModsBrowserReset") then
			local pModsMenu = ContextPtr:LookUpControl("ModsEULAScreen/ModsBrowser" );
			if(pModsMenu ~= nil) then
				if(pModsMenu:IsHidden()) then
					UIManager:QueuePopup(pModsMenu, PopupPriority.ModsBrowserScreen);
				end
			end 
		elseif (tag == "ModsMenu" ) then
			local pModsMenu = ContextPtr:LookUpControl("ModsEULAScreen/ModsBrowser/ModsMenu" );
			if(pModsMenu ~= nil) then
				if(pModsMenu:IsHidden()) then
					UIManager:QueuePopup(pModsMenu, PopupPriority.ModsMenuScreen);
				end
			end 
	    end
	end
end

Events.SystemUpdateUI.Add( OnSystemUpdateUI );

-------------------------------------------------------------------------------
if Controls.TouchHelpButton ~= nil then
	Controls.TouchHelpButton:SetHide( true );
end
if Controls.TouchControlsMenu ~= nil then
	Controls.TouchControlsMenu:SetHide( true );
end
