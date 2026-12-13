-------------------------------------------------
-- LekmodCivSummary.lua (LEKMOD, 2026-12-13): the summary of a civilization shown when hovering its city banners
-- (CityBannerManager.lua) and its entry in the multiplayer player list (MPList.lua): era, technologies, policies per
-- tree, population, Happiness (after an ideology), cities, wonders, Gold. Moved here from CityBannerManager.lua.
-------------------------------------------------
-- LEKMOD (2026-11-29, multiplayer stutter): the banners are refreshed for every city change of any player, which in
-- multiplayer happens all through your turn. The summary walked the Policies and Buildings tables for every foreign
-- city each time; now the lists are built once and one civilization's summary is reused for a second.
g_LekmodPolicyBranches = nil;	-- { {name, {policy IDs}} }
g_LekmodWonderIDs = nil;
g_LekmodCivSummaryCache = {};	-- player ID -> { time, text }
local function LekmodBuildSummaryLists()
	g_LekmodPolicyBranches = {};
	local byBranch = {};
	for branch in GameInfo.PolicyBranchTypes() do
		local entry = { Locale.ConvertTextKey( branch.Description ), {} };
		table.insert( g_LekmodPolicyBranches, entry );
		byBranch[branch.Type] = entry[2];
	end
	for policy in GameInfo.Policies() do
		local list = policy.PolicyBranchType and byBranch[policy.PolicyBranchType];
		if list ~= nil then
			table.insert( list, policy.ID );
		end
	end
	g_LekmodWonderIDs = {};
	for building in GameInfo.Buildings() do
		local class = GameInfo.BuildingClasses[building.BuildingClass];
		if class ~= nil and class.MaxGlobalInstances > 0 then
			table.insert( g_LekmodWonderIDs, building.ID );
		end
	end
end
function LekmodForeignCivSummary( player )
	local iPlayer = player:GetID();
	local now = os.clock();
	local cached = g_LekmodCivSummaryCache[iPlayer];
	if cached ~= nil and now - cached[1] < 1 then
		return cached[2];
	end
	if g_LekmodPolicyBranches == nil then
		LekmodBuildSummaryLists();
	end
	local lines = {};
	-- the civilization: era, technologies, policies, population, cities, wonders, Gold
	local era = GameInfo.Eras[player:GetCurrentEra()];
	table.insert( lines, Locale.ConvertTextKey( "TXT_KEY_LEKMOD_BANNER_CIV_HEAD", player:GetCivilizationShortDescriptionKey(), player:GetName(), era and era.Description or "" ) );
	local parts = { Locale.ConvertTextKey( "TXT_KEY_LEKMOD_BANNER_CIV_TECHS", Teams[player:GetTeam()]:GetTeamTechs():GetNumTechsKnown() ) };
	for _, entry in ipairs( g_LekmodPolicyBranches ) do
		local n = 0;
		for _, iPolicy in ipairs( entry[2] ) do
			if player:HasPolicy( iPolicy ) then n = n + 1; end
		end
		if n > 0 then
			table.insert( parts, entry[1] .. " " .. n );	-- "Honor 2" (user, 2026-11-28)
		end
	end
	table.insert( lines, table.concat( parts, ", " ) );
	local s = player:GetTotalPopulation() .. " [ICON_CITIZEN]";
	if player:GetLateGamePolicyTree() ~= -1 then
		local iHappy = player:GetExcessHappiness();
		s = s .. ", " .. iHappy .. (iHappy >= 0 and " [ICON_HAPPINESS_1]" or " [ICON_HAPPINESS_4]");
	end
	s = s .. ", " .. Locale.ConvertTextKey( "TXT_KEY_LEKMOD_BANNER_CIV_CITIES", player:GetNumCities() );
	local wonders = {};
	for _, iBuilding in ipairs( g_LekmodWonderIDs ) do
		if player:CountNumBuildings( iBuilding ) > 0 then
			table.insert( wonders, Locale.ConvertTextKey( GameInfo.Buildings[iBuilding].Description ) );
		end
	end
	s = s .. ", " .. Locale.ConvertTextKey( "TXT_KEY_LEKMOD_BANNER_CIV_WONDERS", #wonders );
	if #wonders > 0 then
		s = s .. ": " .. table.concat( wonders, ", " );
	end
	table.insert( lines, s );
	table.insert( lines, Locale.ConvertTextKey( "TXT_KEY_LEKMOD_BANNER_CIV_GOLD", player:GetGold(), string.format( "%+d", player:CalculateGoldRate() ) ) );
	local text = table.concat( lines, "[NEWLINE]" );
	g_LekmodCivSummaryCache[iPlayer] = { now, text };
	return text;
end
function LekmodResetCivSummaryCache()
	g_LekmodCivSummaryCache = {};
end
