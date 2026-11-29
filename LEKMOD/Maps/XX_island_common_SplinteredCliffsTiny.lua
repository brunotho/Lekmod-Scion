-- Sea stacks: a short row of single-tile mountain islets off the coast, roughly parallel to the shore
-- (eroded-cliff look, e.g. the Twelve Apostles). Since 2026-11-29 (user: the regular row looked poor) 2-3 stacks,
-- 1-3 water tiles between neighbouring stacks, and only the first stack keeps exactly one water tile to the
-- mainland; each other stack stands 1-3 water tiles off the coast. Two rows on the same map never use the same
-- number of stacks.

include("X_IslandHelpers");

local CONFIG = {
	STACKS_MIN = 2, STACKS_RANGE = 1,  -- 2..3 stacks
	SHORE_GAP = 2,                     -- hex distance to the nearest land (2 = one water tile between)
	GAP_MIN = 1, GAP_RANGE = 2,        -- water tiles between neighbouring stacks: 1..3
	SCAN_RADIUS = 8,                   -- local window for the distance-to-land field
	OUT_ONE_PCT = 35, OUT_TWO_PCT = 30, -- per stack after the first: one / two tiles further out (else stays)
};

local function isLand(plotTypes, x, y, iW)
	local t = plotTypes[y * iW + x + 1];
	return t == PlotTypes.PLOT_LAND or t == PlotTypes.PLOT_HILLS or t == PlotTypes.PLOT_MOUNTAIN;
end

function TryPlaceSplinteredCliffsTinyIsland(plotTypes, centerX, centerY, islLandInRing, params)
	local pullBack = params.pullBack or 0;
	local effMin = params.effMin or 2;
	local effMax = params.effMax or 4;
	local effRadius = islLandInRing - pullBack;
	if effRadius < effMin or effRadius > effMax then return false; end

	local iW, iH = params.iW, params.iH;
	local wrapX, wrapY = params.wrapX, params.wrapY;
	local cx = WrapCoord(centerX, iW, wrapX);
	local cy = WrapCoord(centerY, iH, wrapY);
	if cx < 0 or cx >= iW or cy < 2 or cy >= iH - 2 then return false; end

	-- Distance to the mainland in a local window (BFS from mainland tiles; any land if the engine did
	-- not pass the mainland mask). Other land only has to be avoided (no neighbouring land at all).
	local dist, q = {}, {};
	local window = GetHexDisk(cx, cy, CONFIG.SCAN_RADIUS, iW, iH, wrapX, wrapY);
	local inWin = {};
	for _, t in ipairs(window) do
		local k = t[2] * iW + t[1];
		inWin[k] = true;
		local isMain = params.mainland and params.mainland[k + 1] or (not params.mainland and isLand(plotTypes, t[1], t[2], iW));
		if isMain then
			dist[k] = 0;
			q[#q + 1] = k;
		end
	end
	local h = 1;
	while h <= #q do
		local k = q[h];
		h = h + 1;
		for d = 1, 6 do
			local nx, ny = GetHexNeighbor(k % iW, math.floor(k / iW), d, iW, iH, wrapX, wrapY);
			local nk = ny * iW + nx;
			if nx >= 0 and nx < iW and ny >= 0 and ny < iH and inWin[nk] and dist[nk] == nil then
				dist[nk] = dist[k] + 1;
				q[#q + 1] = nk;
			end
		end
	end
	local function onBand(x, y, gap)
		if y < 2 or y >= iH - 2 or dist[y * iW + x] ~= (gap or CONFIG.SHORE_GAP) then return false; end
		if isLand(plotTypes, x, y, iW) then return false; end
		for d = 1, 6 do
			local nx, ny = GetHexNeighbor(x, y, d, iW, iH, wrapX, wrapY);
			if nx >= 0 and nx < iW and ny >= 0 and ny < iH and isLand(plotTypes, nx, ny, iW) then return false; end
		end
		return true;
	end
	if not onBand(cx, cy) then return false; end

	local stacks = { { cx, cy } };
	local function clearOfStacks(x, y)
		for _, s in ipairs(stacks) do
			if Map.PlotDistance(s[1], s[2], x, y) < 2 then return false; end
		end
		return true;
	end
	local want = CONFIG.STACKS_MIN + Map.Rand(CONFIG.STACKS_RANGE + 1, "seaStackCount");
	-- Stack counts already used by other rows on this map (reset with _island_placed each engine run).
	local usedCounts = (_island_placed and _island_placed.seaStackCounts) or {};
	if usedCounts[want] then
		local free = {};
		for c = CONFIG.STACKS_MIN, CONFIG.STACKS_MIN + CONFIG.STACKS_RANGE do
			if not usedCounts[c] then free[#free + 1] = c; end
		end
		if #free == 0 then return false; end
		want = free[1 + Map.Rand(#free, "seaStackCountFree")];
	end
	-- Each next stack: 1-3 water tiles (2-4 steps) from the previous one, on the one-water-tile band, extending
	-- the row (furthest from the first stack; the second stack picks a side at random).
	while #stacks < want do
		local last = stacks[#stacks];
		local best, bestD, ties = nil, -1, {};
		local step = 1 + CONFIG.GAP_MIN + Map.Rand(CONFIG.GAP_RANGE + 1, "seaStackGap");
		for _, t in ipairs(GetHexRingAtRadius(last[1], last[2], step, iW, iH, wrapX, wrapY)) do
			if onBand(t[1], t[2]) and clearOfStacks(t[1], t[2]) then
				local d = (#stacks == 1) and 0 or Map.PlotDistance(stacks[1][1], stacks[1][2], t[1], t[2]);
				if d > bestD then
					bestD = d;
					ties = { t };
				elseif d == bestD then
					ties[#ties + 1] = t;
				end
			end
		end
		if #ties == 0 then break; end
		best = ties[1 + Map.Rand(#ties, "seaStackPick")];
		-- Only accept moves that actually extend the row.
		if #stacks >= 2 and bestD <= Map.PlotDistance(stacks[1][1], stacks[1][2], last[1], last[2]) then break; end
		stacks[#stacks + 1] = best;
	end
	if #stacks < CONFIG.STACKS_MIN or usedCounts[#stacks] then return false; end

	-- Distance to the coast: the first stack always stays on the one-water-tile band (the row's mainland
	-- anchor); every other stack steps 0, 1 or 2 tiles further out (1-3 water tiles to the shore).
	for si = 2, #stacks do
		local roll = Map.Rand(100, "seaStackOut");
		local steps = 0;
		if roll < CONFIG.OUT_TWO_PCT then
			steps = 2;
		elseif roll < CONFIG.OUT_TWO_PCT + CONFIG.OUT_ONE_PCT then
			steps = 1;
		end
		for _ = 1, steps do
			local s = stacks[si];
			local band = dist[s[2] * iW + s[1]] or CONFIG.SHORE_GAP;
			local opts = {};
			for d = 1, 6 do
				local nx, ny = GetHexNeighbor(s[1], s[2], d, iW, iH, wrapX, wrapY);
				if nx >= 0 and nx < iW and ny >= 0 and ny < iH and onBand(nx, ny, band + 1) then
					local ok = true;
					for sj, o in ipairs(stacks) do
						if sj ~= si and Map.PlotDistance(o[1], o[2], nx, ny) < 2 then ok = false; break; end
					end
					if ok then opts[#opts + 1] = { nx, ny }; end
				end
			end
			if #opts == 0 then break; end
			stacks[si] = opts[1 + Map.Rand(#opts, "seaStackOutPick")];
		end
	end

	for _, s in ipairs(stacks) do
		plotTypes[s[2] * iW + s[1] + 1] = PlotTypes.PLOT_MOUNTAIN;
	end
	-- New table (not in-place): the engine rolls _island_placed back by shallow copy on a rejected placement.
	if not _island_placed then _island_placed = {}; end
	local counts = {};
	for c in pairs(usedCounts) do counts[c] = true; end
	counts[#stacks] = true;
	_island_placed.seaStackCounts = counts;
	return true, cx, cy;
end
