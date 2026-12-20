-------------------------------------------------
-- LEKMOD: city screen buttons for Lekmod's own actions, in their own context (loaded by InGame.lua) so that they
-- also work with EUI's city screen (user, 2026-12-17). Until then they were part of Lekmod's CityView.
--   Liberate: give a City-State's city you hold back to it (two clicks: the first one asks for confirmation)
-- SPECIAL_CITY_STATES
-------------------------------------------------

local SMALL_UI_OFFSET_X = 38; -- the small city screen sits further right (CityView_small.xml)

local g_iLiberateConfirmCity = -1;

local function IsCityScreenOpen()
	return UI.IsCityScreenUp() and UI.GetHeadSelectedCity() ~= nil;
end

local function PlaceButtons()
	local x = OptionsManager.GetSmallUIAssets() and SMALL_UI_OFFSET_X or 0;
	Controls.LiberateButton:SetOffsetX(x);
end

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
		Controls.LiberateButton:SetHide(true);
		return;
	end
	if (g_iLiberateConfirmCity ~= pCity:GetID()) then
		g_iLiberateConfirmCity = -1;
	end
	Controls.LiberateButton:SetHide(false);
	-- (user, 2026-12-18) not while an enemy military unit is within 4 tiles: greyed out with the reason
	local bThreat = (pCity.IsUnderThreat ~= nil) and pCity:IsUnderThreat();
	if bThreat then
		g_iLiberateConfirmCity = -1;
	end
	Controls.LiberateButton:SetDisabled(bThreat or not Players[Game.GetActivePlayer()]:IsTurnActive());
	local strTip = Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LIBERATE_BUTTON_TT", Players[iTarget]:GetCivilizationShortDescriptionKey());
	if bThreat then
		Controls.LiberateLabel:SetText("[COLOR:150:150:150:255]" .. Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LIBERATE_BUTTON_TEXT") .. "[ENDCOLOR]");
		strTip = strTip .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_CITYVIEW_LIBERATE_THREAT");
	elseif (g_iLiberateConfirmCity == pCity:GetID()) then
		Controls.LiberateLabel:LocalizeAndSetText("TXT_KEY_CITYVIEW_LIBERATE_CONFIRM_TEXT");
	else
		Controls.LiberateLabel:LocalizeAndSetText("TXT_KEY_CITYVIEW_LIBERATE_BUTTON_TEXT");
	end
	Controls.LiberateButton:SetToolTipString(strTip);
end

Controls.LiberateButton:RegisterCallback(Mouse.eLClick, function()
	local pCity = UI.GetHeadSelectedCity();
	local iTarget = LiberateTarget(pCity);
	if (iTarget < 0 or not Players[Game.GetActivePlayer()]:IsTurnActive() or (pCity.IsUnderThreat ~= nil and pCity:IsUnderThreat())) then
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
		Controls.LiberateButton:SetHide(true);
		return;
	end
	local pCity = UI.GetHeadSelectedCity();
	PlaceButtons();
	UpdateLiberateButton(pCity);
end

-- the confirmation step resets when the city screen opens or closes and at every turn start
local function ResetConfirm()
	g_iLiberateConfirmCity = -1;
end

Events.SerialEventEnterCityScreen.Add(function() ResetConfirm(); Update(); end);
Events.SerialEventExitCityScreen.Add(function()
	ResetConfirm();
	Controls.LiberateButton:SetHide(true);
end);
Events.SerialEventCityScreenDirty.Add(Update);
Events.SerialEventCityInfoDirty.Add(Update);
Events.SerialEventGameDataDirty.Add(Update);
Events.ActivePlayerTurnStart.Add(function() ResetConfirm(); Update(); end);
Events.ActivePlayerTurnEnd.Add(Update);

Update();
