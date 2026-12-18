-------------------------------------------------
-- LEKMOD: city screen buttons for Lekmod's own actions, in their own context (loaded by InGame.lua) so that they
-- also work with EUI's city screen (user, 2026-12-17). Until then they were part of Lekmod's CityView.
--   Clausewitz's Legacy: Berlin's heir uses it in Berlin (Game.LekmodGetBerlin, network code -27)
--   Liberate: give a City-State's city you hold back to it (two clicks: the first one asks for confirmation)
-- LEKMOD_SPECIAL_CITY_STATES
-------------------------------------------------

local SMALL_UI_OFFSET_X = 38; -- the small city screen sits further right (CityView_small.xml)

local g_iLiberateConfirmCity = -1;

local function IsCityScreenOpen()
	return UI.IsCityScreenUp() and UI.GetHeadSelectedCity() ~= nil;
end

local function PlaceButtons()
	local x = OptionsManager.GetSmallUIAssets() and SMALL_UI_OFFSET_X or 0;
	Controls.LekmodBerlinButton:SetOffsetX(x);
	Controls.LekmodLiberateButton:SetOffsetX(x);
end

-------------------------------------------------
-- Clausewitz's Legacy
-------------------------------------------------
local function UpdateBerlinButton(pCity)
	local berlin = (Game.LekmodGetBerlin ~= nil) and Game.LekmodGetBerlin() or nil;
	local iPlayer = Game.GetActivePlayer();
	if (pCity == nil or berlin == nil or berlin.State ~= 2 or berlin.Heir ~= iPlayer or berlin.CityOwner ~= iPlayer or berlin.CityID ~= pCity:GetID() or pCity:GetOwner() ~= iPlayer) then
		Controls.LekmodBerlinButton:SetHide(true);
		return;
	end
	Controls.LekmodBerlinButton:SetHide(false);
	local iWait = berlin.CooldownEnd - Game.GetGameTurn();
	local strTT = Locale.ConvertTextKey("TXT_KEY_LEKMOD_BERLIN_BUTTON_TT");
	if (iWait > 0) then
		strTT = strTT .. "[NEWLINE][NEWLINE][COLOR_WARNING_TEXT]" .. Locale.ConvertTextKey("TXT_KEY_LEKMOD_BERLIN_BUTTON_WAIT", iWait) .. "[ENDCOLOR]";
	end
	Controls.LekmodBerlinButton:SetDisabled(iWait > 0 or not Players[iPlayer]:IsTurnActive());
	Controls.LekmodBerlinButton:SetToolTipString(strTT);
	-- the cooldown's turns left in the label: "Clausewitz's Legacy (19)"
	local strLabel = Locale.ConvertTextKey("TXT_KEY_LEKMOD_BERLIN_BUTTON");
	if (iWait > 0) then
		strLabel = strLabel .. " (" .. iWait .. ")";
	end
	Controls.LekmodBerlinLabel:SetText(strLabel);
end

Controls.LekmodBerlinButton:RegisterCallback(Mouse.eLClick, function()
	local pCity = UI.GetHeadSelectedCity();
	if (pCity ~= nil and Players[Game.GetActivePlayer()]:IsTurnActive()) then
		Network.SendGiftUnit(pCity:GetID(), -27);
		Controls.LekmodBerlinButton:SetDisabled(true);
	end
end);

-------------------------------------------------
-- Liberate
-------------------------------------------------
local function LiberateTarget(pCity)
	if (pCity == nil) then
		return -1;
	end
	local iPlayer = Game.GetActivePlayer();
	if (pCity:GetOwner() ~= iPlayer or pCity:IsRazing()) then
		return -1;
	end
	local iOriginal = pCity:GetOriginalOwner();
	if (iOriginal == iPlayer or iOriginal < 0 or Players[iOriginal] == nil or not Players[iOriginal]:IsMinorCiv()) then
		return -1;
	end
	return iOriginal;
end

local function UpdateLiberateButton(pCity)
	local iTarget = LiberateTarget(pCity);
	if (iTarget < 0) then
		g_iLiberateConfirmCity = -1;
		Controls.LekmodLiberateButton:SetHide(true);
		return;
	end
	if (g_iLiberateConfirmCity ~= pCity:GetID()) then
		g_iLiberateConfirmCity = -1;
	end
	Controls.LekmodLiberateButton:SetHide(false);
	-- (user, 2026-12-18) not while an enemy military unit is within 4 tiles: greyed out with the reason
	local bThreat = (pCity.LekmodIsUnderThreat ~= nil) and pCity:LekmodIsUnderThreat();
	if bThreat then
		g_iLiberateConfirmCity = -1;
	end
	Controls.LekmodLiberateButton:SetDisabled(bThreat or not Players[Game.GetActivePlayer()]:IsTurnActive());
	local strTip = Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LEKMOD_LIBERATE_BUTTON_TT", Players[iTarget]:GetCivilizationShortDescriptionKey());
	if bThreat then
		Controls.LekmodLiberateLabel:SetText("[COLOR:150:150:150:255]" .. Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LEKMOD_LIBERATE_BUTTON_TEXT") .. "[ENDCOLOR]");
		strTip = strTip .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LEKMOD_LIBERATE_THREAT");
	elseif (g_iLiberateConfirmCity == pCity:GetID()) then
		Controls.LekmodLiberateLabel:LocalizeAndSetText("TXT_KEY_CITYVIEW_LEKMOD_LIBERATE_CONFIRM_TEXT");
	else
		Controls.LekmodLiberateLabel:LocalizeAndSetText("TXT_KEY_CITYVIEW_LEKMOD_LIBERATE_BUTTON_TEXT");
	end
	Controls.LekmodLiberateButton:SetToolTipString(strTip);
end

Controls.LekmodLiberateButton:RegisterCallback(Mouse.eLClick, function()
	local pCity = UI.GetHeadSelectedCity();
	local iTarget = LiberateTarget(pCity);
	if (iTarget < 0 or not Players[Game.GetActivePlayer()]:IsTurnActive() or (pCity.LekmodIsUnderThreat ~= nil and pCity:LekmodIsUnderThreat())) then
		return;
	end
	if (g_iLiberateConfirmCity ~= pCity:GetID()) then
		g_iLiberateConfirmCity = pCity:GetID();
		UpdateLiberateButton(pCity);
		return;
	end
	g_iLiberateConfirmCity = -1;
	Network.SendLiberateMinor(iTarget, pCity:GetID());
	Events.SerialEventExitCityScreen();
end);

-------------------------------------------------
-- Refresh
-------------------------------------------------
local function Update()
	if (not IsCityScreenOpen()) then
		Controls.LekmodBerlinButton:SetHide(true);
		Controls.LekmodLiberateButton:SetHide(true);
		return;
	end
	local pCity = UI.GetHeadSelectedCity();
	PlaceButtons();
	UpdateLiberateButton(pCity);
	UpdateBerlinButton(pCity);
end

-- the confirmation step resets when the city screen opens or closes and at every turn start
local function ResetConfirm()
	g_iLiberateConfirmCity = -1;
end

Events.SerialEventEnterCityScreen.Add(function() ResetConfirm(); Update(); end);
Events.SerialEventExitCityScreen.Add(function()
	ResetConfirm();
	Controls.LekmodBerlinButton:SetHide(true);
	Controls.LekmodLiberateButton:SetHide(true);
end);
Events.SerialEventCityScreenDirty.Add(Update);
Events.SerialEventCityInfoDirty.Add(Update);
Events.SerialEventGameDataDirty.Add(Update);
Events.ActivePlayerTurnStart.Add(function() ResetConfirm(); Update(); end);
Events.ActivePlayerTurnEnd.Add(Update);

Update();
