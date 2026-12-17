-------------------------------------------------
-- LEKMOD: City-State war declaration helpers (LEKMOD_CS_WAR_DECLARATION_PENALTIES), shared by CityStateStatusHelper
-- and the City-State popup. Kept apart so that the popup still finds them when EUI replaces CityStateStatusHelper.
-------------------------------------------------
-- LEKMOD_CS_WAR_DECLARATION_PENALTIES begin
-- Nemesis: the major declared war on this city-state too often; it never makes peace
function IsCityStateNemesis(iMajor, iMinor)
	local pMinor = Players[iMinor];
	return pMinor ~= nil and pMinor.IsMinorCivNemesis ~= nil and pMinor:IsMinorCivNemesis(iMajor);
end

function GetCityStateNemesisToolTip(iMajor, iMinor)
	local pMinor = Players[iMinor];
	return Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_NEMESIS_TT", pMinor:GetCivilizationShortDescriptionKey(), pMinor:GetMinorCivWarDeclarations(iMajor));
end

-- Wary/alienated penalties of this city-state and the major's standing with city-states; nil when there are none
function GetCityStateWarPenaltyToolTip(iMajor, iMinor)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];
	if (pMajor == nil or pMinor == nil or pMinor.GetMinorCivWaryLevel == nil) then
		return nil;
	end
	local lines = {};
	local iWary = pMinor:GetMinorCivWaryLevel(iMajor);
	local iAlienated = pMinor:GetMinorCivAlienatedLevel(iMajor);
	if (iWary > 0 or iAlienated > 0) then
		local strPenalties = Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_PENALTIES_HEADER");
		if (iWary > 0) then
			strPenalties = strPenalties .. "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_WARY_TT", iWary * GameDefines["MINOR_WARY_ANCHOR_PER_LEVEL"]);
		end
		if (iAlienated > 0) then
			strPenalties = strPenalties .. "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_ALIENATED_TT", iAlienated * GameDefines["MINOR_ALIENATED_DECAY_PER_LEVEL"]);
		end
		table.insert(lines, strPenalties);
	end
	local iDeclarations = pMajor:GetCityStateWarDeclarations();
	if (iDeclarations > 0) then
		local iLevel = math.min(iDeclarations, 4);
		table.insert(lines, Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_STANDING_TT", "TXT_KEY_LEKMOD_CS_AGGRESSION_LEVEL_" .. iLevel, iDeclarations));
	end
	if (#lines == 0) then
		return nil;
	end
	return table.concat(lines, "[NEWLINE][NEWLINE]");
end

-- What declaring war on this city-state would do (war button tooltip)
function GetCityStateWarPreviewToolTip(iMajor, iMinor)
	local pMajor = Players[iMajor];
	local pMinor = Players[iMinor];
	if (pMajor == nil or pMinor == nil or pMajor.GetCityStateWarDeclarations == nil) then
		return nil;
	end
	local iLevel = math.min(pMajor:GetCityStateWarDeclarations() + 1, 4);
	local strTT = Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_WAR_PREVIEW_TT", "TXT_KEY_LEKMOD_CS_AGGRESSION_LEVEL_" .. iLevel, "TXT_KEY_LEKMOD_CS_AGGRESSION_EFFECTS_" .. iLevel);
	if (pMinor:GetMinorCivWarDeclarations(iMajor) + 1 == GameDefines["MINOR_NEMESIS_WAR_DECLARATIONS"]) then
		strTT = strTT .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_LEKMOD_CS_WAR_PREVIEW_NEMESIS_TT", pMinor:GetCivilizationShortDescriptionKey());
	end
	return strTT;
end
-- LEKMOD_CS_WAR_DECLARATION_PENALTIES end
