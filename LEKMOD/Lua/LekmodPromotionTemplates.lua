-- LEKMOD (2026-11-05, New Specs 10): promotion templates.
-- Per unit combat type (Armor, Gun, Melee, ...) two templates of up to 4 promotions and one Auto toggle.
-- Auto (user 2026-12-04): every city (not puppets) is on template 1 or 2, separately for each unit type (user 2026-12-07);
-- a new unit of a type with Auto on gets that type's template of the city it comes from (a City-State's gift: the nearest
-- city). The cities are listed right of the panel while Auto is on, for the type the panel shows, and are dragged from
-- one template's zone to the other's (network -35 per city and type).
-- The templates live on this PC (Modding.OpenUserData "LekmodPromotionTemplates") and are sent to the game once
-- (Network -30, only entries that differ from what the game already has); the DLL keeps them in the save and applies
-- the Auto one itself when a unit is trained, bought or gifted by a City-State. A click (or Shift+1 / Shift+2) on a
-- template sends one message (-31 / -32) and the DLL gives the unit as many of its promotions as it can pick.
--
-- Visibility: the panel opens by itself when the selected unit can pick a promotion and its type has no Auto
-- template (the X closes it for that unit until its state changes). "Always show" (Shift+T, or Map Options >
-- Promotion templates; option LEK_PromoTemplatesShown) keeps it open, also without a selected unit.
include( "IconSupport" );
include( "InstanceManager" );

local MAX_PROMOS = 4;
local NUM_SLOTS = 2;
local PICK_COLUMNS = 8;
local PICK_SIZE = 48;

local g_UserData = nil;
pcall( function() g_UserData = Modding.OpenUserData( "LekmodPromotionTemplates", 1 ); end );
local g_Options = nil;
pcall( function() g_Options = Modding.OpenUserData( "Enhanced User Interface Options", 1 ); end );

local g_IconIM = { InstanceManager:new( "TemplateIconInstance", "Icon", Controls.Icons1 ),
                   InstanceManager:new( "TemplateIconInstance", "Icon", Controls.Icons2 ) };
local g_PickIM = InstanceManager:new( "PickInstance", "Button", Controls.PickArea );

local g_PendingSync = false;
g_CityPending = {};            -- city ID * 64 + unit combat ID -> template (1/2) chosen while the turn was ended (sent at the next turn start)
local g_ViewCombat = nil;      -- UnitCombatInfos row the panel shows (follows the selected unit, or the dropdown)
local g_LastUnit = nil;        -- ID of the unit the view last followed
local g_BuilderSlot = nil;
local g_BuilderSeq = {};
local g_DismissUnit = nil;     -- the X closed the automatic panel for this unit ...
local g_DismissReady = nil;    -- ... while its "can pick a promotion" state stays the same

----------------------------------------------------------------
-- local storage: "<UNITCOMBAT>_<slot>" = "PROMOTION_A,PROMOTION_B". Auto is not stored on the PC: it belongs to the
-- game (the DLL saves it), so every new game starts with Auto off (user, 2026-11-05)
----------------------------------------------------------------
local function GetValue( key )
	if g_UserData == nil then return nil; end
	local ok, v = pcall( function() return g_UserData.GetValue( key ); end );
	if ok then return v; end
	return nil;
end
local function SetValue( key, value )
	if g_UserData == nil then return; end
	pcall( function() g_UserData.SetValue( key, value ); end );
end

-- the template's promotion rows (GameInfo.UnitPromotions), unknown types dropped
function LekmodPTLoad( combatType, slot )
	local list = {};
	local s = GetValue( combatType .. "_" .. slot );
	if type( s ) == "string" then
		for promoType in string.gmatch( s, "[^,]+" ) do
			local promo = GameInfo.UnitPromotions[promoType];
			if promo ~= nil and #list < MAX_PROMOS then
				table.insert( list, promo );
			end
		end
	end
	return list;
end
local g_AutoOn = {};   -- combat type -> Auto on in this game (read from the game at load, then kept here)
local function AnyTemplate( combatType )
	for slot = 1, NUM_SLOTS do
		if #LekmodPTLoad( combatType, slot ) > 0 then
			return true;
		end
	end
	return false;
end
function LekmodPTAutoOn( combatType )
	return g_AutoOn[combatType] == true and AnyTemplate( combatType );
end
local function SaveTemplate( combatType, slot, list )
	local types = {};
	for _, promo in ipairs( list ) do
		table.insert( types, promo.Type );
	end
	SetValue( combatType .. "_" .. slot, table.concat( types, "," ) );
	if not AnyTemplate( combatType ) then
		g_AutoOn[combatType] = false;
	end
end

-- "Always show" option
function LekmodPTAlwaysShown()
	return g_Options ~= nil and g_Options.GetValue( "LEK_PromoTemplatesShown" ) == 1;
end
local function SetAlwaysShown( bOn )
	if g_Options ~= nil then
		g_Options.SetValue( "LEK_PromoTemplatesShown", bOn and 1 or 0 );
	end
	LuaEvents.LekmodPromoTemplatesShownChanged();
end

----------------------------------------------------------------
-- sending the templates to the game (only differences; never after the turn was ended: that would un-end it)
----------------------------------------------------------------
local function SendEntry( combatID, slot0, field, value )
	local data = ((combatID * NUM_SLOTS + slot0) * 5 + field) * 1024 + value + 1;
	Network.SendGiftUnit( data, -30 );
end
function LekmodPTSync()
	local pPlayer = Players[Game.GetActivePlayer()];
	if pPlayer == nil or pPlayer.LekmodGetPromotionTemplate == nil or not pPlayer:IsHuman() then
		return;
	end
	if Network.HasSentNetTurnComplete() then
		g_PendingSync = true;
		return;
	end
	g_PendingSync = false;
	for combat in GameInfo.UnitCombatInfos() do
		local autoSlot = LekmodPTAutoOn( combat.Type ) and 1 or 0;
		for slot = 1, NUM_SLOTS do
			local list = LekmodPTLoad( combat.Type, slot );
			local cur = { pPlayer:LekmodGetPromotionTemplate( combat.ID, slot - 1 ) };
			for field = 1, MAX_PROMOS do
				local want = (list[field] ~= nil) and list[field].ID or -1;
				if cur[field] ~= want then
					SendEntry( combat.ID, slot - 1, field - 1, want );
				end
			end
			-- Auto last, so the template is complete when it switches on (the game keeps only one Auto per type)
			local wantAuto = (autoSlot == slot) and 1 or 0;
			if cur[MAX_PROMOS + 1] ~= wantAuto and (wantAuto == 1 or autoSlot == 0) then
				SendEntry( combat.ID, slot - 1, MAX_PROMOS, wantAuto );
			end
		end
	end
	-- cities moved to the other template while the turn was ended
	if pPlayer.LekmodGetCityPromotionTemplate ~= nil then
		for key, slot in pairs( g_CityPending ) do
			local cityID, combatID = math.floor( key / 64 ), key % 64;
			if pPlayer:GetCityByID( cityID ) ~= nil and pPlayer:LekmodGetCityPromotionTemplate( cityID, combatID ) ~= slot then
				Network.SendGiftUnit( key * 2 + slot - 1, -35 );
			end
		end
	end
	g_CityPending = {};
end

----------------------------------------------------------------
-- promotions of a combat type and their prerequisites
----------------------------------------------------------------
local g_CombatPromos = {};   -- combat type -> list of promotion rows, in ID order
local g_OrPrereqs = nil;     -- promotion type -> list of types (any one of them)
local function CombatPromotions( combatType )
	if g_CombatPromos[combatType] ~= nil then
		return g_CombatPromos[combatType];
	end
	local list, seen = {}, {};
	for row in GameInfo.UnitPromotions_UnitCombats{ UnitCombatType = combatType } do
		local promo = GameInfo.UnitPromotions[row.PromotionType];
		if promo ~= nil and not seen[promo.ID] and not promo.CannotBeChosen and not promo.InstaHeal then
			seen[promo.ID] = true;
			table.insert( list, promo );
		end
	end
	table.sort( list, function( a, b ) return a.ID < b.ID; end );
	g_CombatPromos[combatType] = list;
	return list;
end
local function OrPrereqs( promo )
	if g_OrPrereqs == nil then
		g_OrPrereqs = {};
		pcall( function()
			for row in DB.Query( "SELECT PromotionType, PrerequisitePromotion FROM UnitPromotions_PromotionPrereqOrs" ) do
				g_OrPrereqs[row.PromotionType] = g_OrPrereqs[row.PromotionType] or {};
				table.insert( g_OrPrereqs[row.PromotionType], row.PrerequisitePromotion );
			end
		end );
	end
	local list = {};
	for _, t in ipairs( g_OrPrereqs[promo.Type] or {} ) do
		table.insert( list, t );
	end
	-- (2026-11-29: the PromotionPrereqOr1-9 columns don't exist in Lekmod (LEKMOD_RELOCATE_PROMOTION_PREREQ_ORS moved them to
	-- UnitPromotions_PromotionPrereqOrs); reading them wrote a "Cannot find key" line to Lua.log every time, thousands a game)
	return list;
end
-- can the promotion follow when the unit has (or the template already takes) the promotions in have[type]?
function LekmodPTPrereqsMet( promo, have )
	-- (no PromotionPrereq column in Lekmod either; see OrPrereqs)
	local ors = OrPrereqs( promo );
	if #ors == 0 then
		return true;
	end
	for _, t in ipairs( ors ) do
		if have[t] then
			return true;
		end
	end
	return false;
end

local function SelectedUnit()
	local unit = UI.GetHeadSelectedUnit();
	if unit == nil or unit:GetOwner() ~= Game.GetActivePlayer() then
		return nil;
	end
	return unit;
end
-- what a fresh unit of this type starts with: only promotions that can't be picked (e.g. Prussia's Gehorsam) and only
-- when the selected unit is of the viewed type; chosen and free pickable ones (Alhambra's Drill I) don't count
local function NaiveHave( combat )
	local have = {};
	local unit = SelectedUnit();
	if unit ~= nil and combat ~= nil and unit:GetUnitCombatType() == combat.ID then
		for promo in GameInfo.UnitPromotions() do
			if promo.CannotBeChosen and unit:IsHasPromotion( promo.ID ) then
				have[promo.Type] = true;
			end
		end
	end
	return have;
end
-- the combat type's promotions a fresh unit can ever reach (civ-only lines such as Prussia's need a free promotion
-- other units never have)
function LekmodPTReachable( combat, have )
	local all = CombatPromotions( combat.Type );
	local reach = {};
	local lookup = setmetatable( {}, { __index = function( t, k ) return have[k] or reach[k]; end } );
	local bChanged = true;
	while bChanged do
		bChanged = false;
		for _, promo in ipairs( all ) do
			if not reach[promo.Type] and LekmodPTPrereqsMet( promo, lookup ) then
				reach[promo.Type] = true;
				bChanged = true;
			end
		end
	end
	local list = {};
	for _, promo in ipairs( all ) do
		if reach[promo.Type] then
			table.insert( list, promo );
		end
	end
	return list;
end
local function UnitCombat( unit )
	if unit == nil then return nil; end
	local id = unit:GetUnitCombatType();
	if id == nil or id < 0 then return nil; end
	local combat = GameInfo.UnitCombatInfos[id];
	if combat == nil or #CombatPromotions( combat.Type ) == 0 then return nil; end
	return combat;
end
local function PromoNames( list )
	local names = {};
	for _, promo in ipairs( list ) do
		table.insert( names, "[ICON_BULLET]" .. Locale.ConvertTextKey( promo.Description ) );
	end
	return table.concat( names, "[NEWLINE]" );
end

----------------------------------------------------------------
-- unit type dropdown
----------------------------------------------------------------
-- short names for this panel (user 2026-12-04: no "Units" everywhere); the game's own names elsewhere stay
function LekmodPTCombatName( combat )
	local key = "TXT_KEY_LEKMOD_PT_" .. combat.Type;
	if Locale.HasTextKey( key ) then
		return Locale.ConvertTextKey( key );
	end
	return Locale.ConvertTextKey( combat.Description );
end
local function BuildTypePullDown()
	local pd = Controls.TypePullDown;
	pd:ClearEntries();
	local entries = {};
	for combat in GameInfo.UnitCombatInfos() do
		if #LekmodPTReachable( combat, {} ) > 0 then
			table.insert( entries, { ID = combat.ID, Name = LekmodPTCombatName( combat ) } );
		end
	end
	table.sort( entries, function( a, b ) return Locale.Compare( a.Name, b.Name ) == -1; end );
	for _, e in ipairs( entries ) do
		local inst = {};
		pd:BuildEntry( "InstanceOne", inst );
		inst.Button:SetVoids( e.ID, 0 );
		inst.Button:SetText( e.Name );
	end
	pd:CalculateInternals();
end
Controls.TypePullDown:RegisterSelectionCallback( function( v1, v2 )
	local combat = GameInfo.UnitCombatInfos[v1];
	if combat ~= nil then
		g_ViewCombat = combat;
		LekmodPTRefresh();
	end
end );

----------------------------------------------------------------
-- per-frame work: place the panel again one frame after a refresh, and after a template was applied wait until the
-- unit has its promotions (they come with the network message) to refresh. One handler: a second SetUpdate replaces the first.
----------------------------------------------------------------
g_RepositionPending = false;
g_PollUnit = nil;
g_PollStart = 0;
function LekmodPTOnUpdate()
	if g_RepositionPending then
		g_RepositionPending = false;
		LekmodPTPosition();
	end
	if g_PollUnit ~= nil then
		local u = Players[Game.GetActivePlayer()]:GetUnitByID( g_PollUnit );
		if u == nil or not u:IsPromotionReady() or os.clock() - g_PollStart > 3 then
			g_PollUnit = nil;
			LekmodPTRefresh();   -- sets g_RepositionPending again: handled next frame
		end
	end
	if g_CityZonesShown then
		LekmodPTDragUpdate();
	end
	if not g_RepositionPending and g_PollUnit == nil and not g_CityZonesShown then
		ContextPtr:ClearUpdate();
	end
end

----------------------------------------------------------------
-- the panel
----------------------------------------------------------------
-- right above the unit panel's action box (promotions, builds) when it shows, else above the unit info frame; as far
-- from it as that box is from the action buttons on its left. Both change, so this reads their real place every time.
-- Measured on screenshots (2026-11-05): the unit panel's frames (Grid9DetailFive140) show their border at the control's
-- top edge, while our panel's frame (Grid9DetailSix140) draws its border about 35 px inside the control's top and bottom.
local PANEL_GAP = 14;
local PANEL_INSET = 35;
local function LookUp( path )
	local control = nil;
	pcall( function() control = ContextPtr:LookUpControl( path ); end );
	return control;
end
function LekmodPTPosition()
	local box = LookUp( "/InGame/WorldView/UnitPanel/WorkerActionPanel" );
	local info = LookUp( "/InGame/WorldView/UnitPanel/LekmodUnitInfoFrame" );
	local x, top = 72, 169;   -- small UI values, if the unit panel can't be read (EUI keeps its own layout)
	if box ~= nil then
		x = box:GetOffsetX();
	end
	if box ~= nil and not box:IsHidden() then
		top = box:GetOffsetY() + box:GetSizeY();
	elseif info ~= nil then
		top = info:GetOffsetY() + info:GetSizeY();
	end
	-- our visible bottom = the visible top below it + the gap
	Controls.Panel:SetOffsetVal( x, top + PANEL_GAP - PANEL_INSET );
	LekmodPTPlaceCityFrame();
end

function LekmodPTRefresh()
	if not Controls.Builder:IsHidden() then
		return;   -- the builder keeps its unit type until it closes
	end
	local unit = SelectedUnit();
	local unitCombat = UnitCombat( unit );
	-- a newly selected unit sets the view to its type; the dropdown can change it afterwards
	local unitID = (unit ~= nil) and unit:GetID() or nil;
	if unitID ~= g_LastUnit then
		g_LastUnit = unitID;
		if unitCombat ~= nil then
			g_ViewCombat = unitCombat;
		end
	end
	if g_ViewCombat == nil then
		g_ViewCombat = unitCombat or GameInfo.UnitCombatInfos["UNITCOMBAT_MELEE"];
	end

	local bReady = (unitCombat ~= nil) and unit:IsPromotionReady();
	if g_DismissUnit ~= unitID or g_DismissReady ~= bReady then
		g_DismissUnit = nil;
	end
	local bAutoOpen = bReady and not LekmodPTAutoOn( unitCombat.Type ) and g_DismissUnit == nil;
	local bShown = (LekmodPTAlwaysShown() or bAutoOpen) and not UI.IsCityScreenUp() and g_ViewCombat ~= nil;
	Controls.Panel:SetHide( not bShown );
	if not bShown then
		g_CityZonesShown = false;
		Controls.CityFrame:SetHide( true );
		return;
	end

	local combat = g_ViewCombat;
	local combatName = LekmodPTCombatName( combat );
	Controls.TypePullDown:GetButton():SetText( combatName );
	-- the template buttons work on the selected unit when it is of the shown type and can pick a promotion
	local bCanApply = bReady and unitCombat.ID == combat.ID;
	local bAuto = LekmodPTAutoOn( combat.Type );
	Controls.Auto:SetCheck( bAuto );
	Controls.AutoBox:SetHide( not AnyTemplate( combat.Type ) );
	Controls.AutoClick:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_LEKMOD_PT_AUTO_TT", combatName ) );
	for slot = 1, NUM_SLOTS do
		local list = LekmodPTLoad( combat.Type, slot );
		local im = g_IconIM[slot];
		im:ResetInstances();
		local apply = Controls["Apply" .. slot];
		local bEmpty = (#list == 0);
		Controls["New" .. slot]:SetHide( not bEmpty );
		Controls["Key" .. slot]:SetHide( bEmpty );
		Controls["Delete" .. slot]:SetHide( bEmpty );
		if bEmpty then
			apply:SetDisabled( false );
			apply:SetAlpha( 1 );
			apply:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_LEKMOD_PT_NEW_TT", combatName ) );
		else
			for _, promo in ipairs( list ) do
				local inst = im:GetInstance();
				IconHookup( promo.PortraitIndex, 32, promo.IconAtlas, inst.Icon );
			end
			Controls["Icons" .. slot]:CalculateSize();
			Controls["Icons" .. slot]:ReprocessAnchoring();
			local tt = Locale.ConvertTextKey( "TXT_KEY_LEKMOD_PT_APPLY_TT", slot, PromoNames( list ) );
			if not bCanApply then
				tt = tt .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_LEKMOD_PT_NOT_READY", combatName );
			end
			apply:SetToolTipString( tt );
			apply:SetDisabled( not bCanApply );
			apply:SetAlpha( bCanApply and 1 or 0.55 );
		end
	end
	Controls.PanelStack:CalculateSize();
	Controls.PanelStack:ReprocessAnchoring();
	LekmodPTPosition();
	LekmodPTLayoutCities( bAuto );
	-- the unit panel resizes its action box on the same events: place the panel again on the next frame
	g_RepositionPending = true;
	ContextPtr:SetUpdate( LekmodPTOnUpdate );
end

-- Shift+1 / Shift+2: the selected unit's own type, also while the panel is closed or shows another type
local function ApplyTemplate( slot )
	local unit = SelectedUnit();
	local combat = UnitCombat( unit );
	if combat == nil or #LekmodPTLoad( combat.Type, slot ) == 0 or not unit:IsPromotionReady() then
		return false;
	end
	if Players[Game.GetActivePlayer()].LekmodGetPromotionTemplate == nil then
		return false;
	end
	LekmodPTSync();   -- the game must have this PC's version of the template first (sends nothing when it already has)
	Network.SendGiftUnit( unit:GetID(), (slot == 1) and -31 or -32 );
	-- the promotions arrive with the network message, and no screen event tells this panel when they did: check every
	-- frame for up to 3 seconds and refresh (the panel closes once the unit has no promotion left to pick)
	g_PollUnit = unit:GetID();
	g_PollStart = os.clock();
	ContextPtr:SetUpdate( LekmodPTOnUpdate );
	return true;
end

local function OnApply( slot )
	if g_ViewCombat == nil then return; end
	if #LekmodPTLoad( g_ViewCombat.Type, slot ) == 0 then
		LekmodPTOpenBuilder( slot );
	else
		ApplyTemplate( slot );
	end
end
local function OnAuto()
	if g_ViewCombat == nil or not AnyTemplate( g_ViewCombat.Type ) then return; end
	g_AutoOn[g_ViewCombat.Type] = not LekmodPTAutoOn( g_ViewCombat.Type );
	LekmodPTSync();
	LekmodPTRefresh();
end
Controls.AutoClick:RegisterCallback( Mouse.eLClick, OnAuto );
local function OnDelete( slot )
	if g_ViewCombat == nil then return; end
	SaveTemplate( g_ViewCombat.Type, slot, {} );
	LekmodPTSync();
	LekmodPTRefresh();
end
for slot = 1, NUM_SLOTS do
	local s = slot;
	Controls["Apply" .. s]:RegisterCallback( Mouse.eLClick, function() OnApply( s ); end );
	Controls["Delete" .. s]:RegisterCallback( Mouse.eLClick, function() OnDelete( s ); end );
end

-- the X: switches "Always show" off and closes the automatic panel for this unit
local function ClosePanel()
	if LekmodPTAlwaysShown() then
		SetAlwaysShown( false );
	end
	local unit = SelectedUnit();
	g_DismissUnit = (unit ~= nil) and unit:GetID() or nil;
	g_DismissReady = (unit ~= nil) and UnitCombat( unit ) ~= nil and unit:IsPromotionReady();
	LekmodPTRefresh();
end
Controls.CloseButton:RegisterCallback( Mouse.eLClick, ClosePanel );

-- Shift+T and Map Options: "Always show" on/off
local function ToggleAlwaysShown()
	local bOn = not LekmodPTAlwaysShown();
	SetAlwaysShown( bOn );
	if not bOn then
		local unit = SelectedUnit();
		g_DismissUnit = (unit ~= nil) and unit:GetID() or nil;
		g_DismissReady = (unit ~= nil) and UnitCombat( unit ) ~= nil and unit:IsPromotionReady();
	end
	LekmodPTRefresh();
end
LuaEvents.LekmodPromoTemplatesShownChanged.Add( function() LekmodPTRefresh(); end );
LuaEvents.LekmodPromoTemplatesToggle.Add( ToggleAlwaysShown );   -- Shift+T (InGame.lua InputHandler)

----------------------------------------------------------------
-- Auto: the cities on template 1 and 2, in a frame right of the panel (like the city screen's production column).
-- Two areas, template 1 above template 2; each lists its cities by age (founding turn). The frame grows sideways as
-- far as the minimap, then the areas get more rows (the frame grows upward). Dragging works as EUI's production
-- queue: a Slider over both areas tracks the held left button, and MouseEnter on a plate or an area of the other
-- template moves the held city there.
----------------------------------------------------------------
local PLATE_W, PLATE_H = 116, 30;
local STEP_X, STEP_Y = 120, 34;
local PAD_X = 24;            -- content inside the frame's visible border (left/right)
local INSET_Y = 35;          -- Grid9DetailSix140 draws its border this far inside the control's top and bottom
local PAD_Y = 18;            -- content inside the visible border (top/bottom)
local AREA_PAD = 3;          -- plates inside their area
local SEP_GAP = 5;           -- area edge to the line between the templates (as the panel's rows: 10 apart, line in the middle)
-- the panel's line between its template rows, measured from the panel control's bottom edge: bottom inset + padding +
-- row 2 (36) + half the row gap (see the XML: content 163 high, centred, row 2 last)
local PANEL_SEP_FROM_BOTTOM = INSET_Y + PAD_Y + 36 + 5;
local MINIMAP_SPACE = 375;   -- the minimap frame (355 wide, 8 px off the right edge) plus a gap
local FRAME_GAP = -12;       -- the two frames' borders just touch (user 2026-12-04; -3 still left a gap: the frame texture has a margin on the sides too)
local MAX_ROWS = 8;
local CITY_SLIDERS = 12;     -- drag trackers in the XML, one per column: at most this many columns
local g_PlateIM = { InstanceManager:new( "CityPlateInstance", "Plate", Controls.Plates1 ),
                    InstanceManager:new( "CityPlateInstance", "Plate", Controls.Plates2 ) };
g_CityZonesShown = false;
local g_FrameBelow = PANEL_SEP_FROM_BOTTOM;   -- the city frame's height below its line

-- right of the panel, its line level with the panel's line between template 1 and 2: template 1's rows grow upward,
-- template 2's downward
function LekmodPTPlaceCityFrame()
	Controls.CityFrame:SetOffsetVal( Controls.Panel:GetOffsetX() + Controls.Panel:GetSizeX() + FRAME_GAP,
		Controls.Panel:GetOffsetY() - (g_FrameBelow - PANEL_SEP_FROM_BOTTOM) );
end
local g_Plates = {};         -- city ID -> { inst, zone }
local g_DragCity = nil;      -- the city under the mouse before the button went down = the one being dragged

-- the assignment is per city and unit type: the type the panel shows
local function CityKey( cityID )
	return cityID * 64 + ((g_ViewCombat ~= nil) and g_ViewCombat.ID or 0);
end

local function CityTemplate( pPlayer, cityID )
	if g_CityPending[CityKey( cityID )] ~= nil then
		return g_CityPending[CityKey( cityID )];
	end
	if pPlayer.LekmodGetCityPromotionTemplate == nil or g_ViewCombat == nil then
		return 1;
	end
	return pPlayer:LekmodGetCityPromotionTemplate( cityID, g_ViewCombat.ID );
end

local function SetCityTemplate( cityID, slot )
	local pPlayer = Players[Game.GetActivePlayer()];
	if pPlayer == nil or g_ViewCombat == nil or CityTemplate( pPlayer, cityID ) == slot then
		return;
	end
	if not Network.HasSentNetTurnComplete() then
		Network.SendGiftUnit( CityKey( cityID ) * 2 + slot - 1, -35 );
	end
	-- shown at once (the game has it a moment later); while the turn is ended it is sent at the next turn start,
	-- because any message now would un-end the turn
	g_CityPending[CityKey( cityID )] = slot;
end

local function SetPlateName( inst, name )
	inst.Name:SetText( name );
	inst.Name:SetHide( false );
	inst.NameSmall:SetHide( true );
	if inst.Name:GetSizeX() > PLATE_W - 8 then
		inst.Name:SetHide( true );
		inst.NameSmall:SetText( name );
		inst.NameSmall:SetHide( false );
	end
end

-- is the left button held down on one of the city columns?
function LekmodPTDragging()
	for c = 1, CITY_SLIDERS do
		local slider = Controls["CitySlider" .. c];
		if not slider:IsHidden() and slider:IsTrackingLeftMouseButton() then
			return true;
		end
	end
	return false;
end

-- the held city moves into this template's area (called from MouseEnter of a plate or an area)
local function DragInto( zone )
	if g_DragCity == nil or not LekmodPTDragging() then
		return false;
	end
	local plate = g_Plates[g_DragCity];
	if plate == nil or plate.zone == zone then
		return true;
	end
	SetCityTemplate( g_DragCity, zone );
	LekmodPTLayoutCities( true );
	return true;
end

function LekmodPTLayoutCities( bAuto )
	local pPlayer = Players[Game.GetActivePlayer()];
	local bShow = bAuto and pPlayer ~= nil and pPlayer.LekmodGetCityPromotionTemplate ~= nil;
	Controls.CityFrame:SetHide( not bShow );
	g_CityZonesShown = bShow;
	g_PlateIM[1]:ResetInstances();
	g_PlateIM[2]:ResetInstances();
	g_Plates = {};
	if not bShow then
		g_DragCity = nil;
		return;
	end

	-- the cities (not puppets), oldest first
	local lists = { {}, {} };
	for pCity in pPlayer:Cities() do
		if not pCity:IsPuppet() then
			local id = pCity:GetID();
			local key = CityKey( id );
			if g_CityPending[key] ~= nil and g_ViewCombat ~= nil and not Network.HasSentNetTurnComplete() and pPlayer:LekmodGetCityPromotionTemplate( id, g_ViewCombat.ID ) == g_CityPending[key] then
				g_CityPending[key] = nil;
			end
			table.insert( lists[CityTemplate( pPlayer, id )], { city = pCity, turn = pCity:GetGameTurnFounded(), id = id } );
		end
	end
	for zone = 1, 2 do
		table.sort( lists[zone], function( a, b )
			if a.turn ~= b.turn then return a.turn < b.turn; end
			return a.id < b.id;
		end );
	end

	-- columns: as many as fit between the panel and the minimap (at least 2), no more than the larger area needs
	local frameX = Controls.Panel:GetOffsetX() + Controls.Panel:GetSizeX() + FRAME_GAP;
	local right = Controls.FullScreen:GetSizeX() - MINIMAP_SPACE;
	local maxCols = math.max( 2, math.floor( (right - frameX - 2 * PAD_X + (STEP_X - PLATE_W)) / STEP_X ) );
	local cols = math.max( 2, math.min( maxCols, CITY_SLIDERS, math.max( #lists[1], #lists[2] ) ) );
	local innerW = cols * STEP_X - (STEP_X - PLATE_W) + 2 * AREA_PAD;

	-- top to bottom: area 1, the line, area 2; no headers (the panel's rows on the left say which is which)
	local function AreaH( n )
		local rows = math.min( MAX_ROWS, math.max( 1, math.ceil( n / cols ) ) );
		return rows * STEP_Y - (STEP_Y - PLATE_H) + 2 * AREA_PAD;
	end
	local h1, h2 = AreaH( #lists[1] ), AreaH( #lists[2] );
	local top1 = INSET_Y + PAD_Y;
	local sepY = top1 + h1 + SEP_GAP;
	local top2 = sepY + SEP_GAP;
	local frameH = top2 + h2 + PAD_Y + INSET_Y;
	local areaTop = { top1, top2 };
	for zone = 1, 2 do
		local areaH = (zone == 1) and h1 or h2;
		local area = Controls["Area" .. zone];
		area:SetOffsetVal( PAD_X, areaTop[zone] );
		area:SetSizeVal( innerW, areaH );
		Controls["Plates" .. zone]:SetOffsetVal( AREA_PAD, AREA_PAD );
		Controls["Plates" .. zone]:SetSizeVal( innerW - 2 * AREA_PAD, areaH - 2 * AREA_PAD );
		for i, e in ipairs( lists[zone] ) do
			local col = (i - 1) % cols;
			local row = math.floor( (i - 1) / cols );
			if row < MAX_ROWS then
				local inst = g_PlateIM[zone]:GetInstance();
				inst.Plate:SetOffsetVal( col * STEP_X, row * STEP_Y );
				SetPlateName( inst, Locale.ConvertTextKey( e.city:GetNameKey() ) );
				inst.Grab:SetHide( true );
				local id, z = e.id, zone;
				inst.Plate:RegisterCallback( Mouse.eMouseEnter, function()
					if not DragInto( z ) then
						g_DragCity = id;
					end
				end );
				g_Plates[id] = { inst = inst, zone = zone };
			end
		end
	end
	-- the line runs from border to border, like the panel's
	Controls.CitySeparator:SetOffsetVal( PAD_X - 17, sepY );
	Controls.CitySeparator:SetSizeVal( innerW + 34, 1 );

	Controls.CityFrame:SetSizeVal( innerW + 2 * PAD_X, frameH );
	g_FrameBelow = frameH - sepY;
	LekmodPTPlaceCityFrame();

	-- the drag trackers: one per column, over both areas
	local tip = Locale.ConvertTextKey( "TXT_KEY_LEKMOD_PT_CITIES_TT" );
	for c = 1, CITY_SLIDERS do
		local slider = Controls["CitySlider" .. c];
		slider:SetHide( c > cols );
		if c <= cols then
			slider:SetOffsetVal( PAD_X + (c - 1) * STEP_X, top1 );
			slider:SetSizeVal( STEP_X, top2 + h2 - top1 );
			slider:SetValue( 0 );
			slider:SetToolTipString( tip );
		end
	end
	ContextPtr:SetUpdate( LekmodPTOnUpdate );
end

Controls.Area1:RegisterCallback( Mouse.eMouseEnter, function() DragInto( 1 ); end );
Controls.Area2:RegisterCallback( Mouse.eMouseEnter, function() DragInto( 2 ); end );

-- every frame while the frame shows: the held city looks picked up (as the city screen's queue)
local g_GrabShown = nil;
function LekmodPTDragUpdate()
	local show = nil;
	if g_DragCity ~= nil and LekmodPTDragging() and g_Plates[g_DragCity] ~= nil then
		show = g_DragCity;
	end
	for id, plate in pairs( g_Plates ) do
		plate.inst.Grab:SetHide( id ~= show );
	end
	g_GrabShown = show;
end

----------------------------------------------------------------
-- the builder (always from a fresh unit's point of view)
----------------------------------------------------------------
function LekmodPTBuilderRefresh()
	for i = 1, MAX_PROMOS do
		local img = Controls["Seq" .. i];
		local promo = g_BuilderSeq[i];
		if promo ~= nil then
			IconHookup( promo.PortraitIndex, 45, promo.IconAtlas, img );
			img:SetHide( false );
			img:SetToolTipString( Locale.ConvertTextKey( promo.Description ) );
		else
			img:SetHide( true );
		end
	end
	local base = NaiveHave( g_ViewCombat );
	local have = {};
	for k, v in pairs( base ) do have[k] = v; end
	local inSeq = {};
	for _, promo in ipairs( g_BuilderSeq ) do
		have[promo.Type] = true;
		inSeq[promo.ID] = true;
	end
	local bFull = (#g_BuilderSeq >= MAX_PROMOS);

	g_PickIM:ResetInstances();
	local list = LekmodPTReachable( g_ViewCombat, base );
	for i, promo in ipairs( list ) do
		local inst = g_PickIM:GetInstance();
		local col = (i - 1) % PICK_COLUMNS;
		local row = math.floor( (i - 1) / PICK_COLUMNS );
		inst.Button:SetOffsetVal( col * PICK_SIZE, row * PICK_SIZE );
		IconHookup( promo.PortraitIndex, 45, promo.IconAtlas, inst.Icon );
		local bOk = not bFull and not inSeq[promo.ID] and LekmodPTPrereqsMet( promo, have );
		inst.Button:SetDisabled( not bOk );
		inst.Icon:SetAlpha( bOk and 1 or 0.3 );
		local tt = Locale.ConvertTextKey( promo.Description );
		if promo.Help ~= nil then
			tt = tt .. "[NEWLINE]" .. Locale.ConvertTextKey( promo.Help );
		end
		inst.Button:SetToolTipString( tt );
		local p = promo;
		inst.Button:RegisterCallback( Mouse.eLClick, function()
			if #g_BuilderSeq < MAX_PROMOS then
				table.insert( g_BuilderSeq, p );
				LekmodPTBuilderRefresh();
			end
		end );
	end
	local rows = math.max( 1, math.ceil( #list / PICK_COLUMNS ) );
	Controls.PickArea:SetSizeVal( PICK_COLUMNS * PICK_SIZE, rows * PICK_SIZE );
	Controls.PickScroll:CalculateInternalSize();
	Controls.UndoButton:SetDisabled( #g_BuilderSeq == 0 );
	Controls.SaveButton:SetDisabled( #g_BuilderSeq == 0 );
end

function LekmodPTOpenBuilder( slot )
	if g_ViewCombat == nil then return; end
	g_BuilderSlot = slot;
	g_BuilderSeq = {};
	Controls.BuilderTitle:LocalizeAndSetText( "TXT_KEY_LEKMOD_PT_BUILDER_TITLE", LekmodPTCombatName( g_ViewCombat ) );
	Controls.Builder:SetHide( false );
	LekmodPTBuilderRefresh();
end
local function CloseBuilder()
	Controls.Builder:SetHide( true );
	g_BuilderSlot = nil;
	g_BuilderSeq = {};
	LekmodPTRefresh();
end
Controls.UndoButton:RegisterCallback( Mouse.eLClick, function()
	table.remove( g_BuilderSeq );
	LekmodPTBuilderRefresh();
end );
Controls.SaveButton:RegisterCallback( Mouse.eLClick, function()
	if g_ViewCombat ~= nil and g_BuilderSlot ~= nil and #g_BuilderSeq > 0 then
		SaveTemplate( g_ViewCombat.Type, g_BuilderSlot, g_BuilderSeq );
		LekmodPTSync();
	end
	CloseBuilder();
end );
Controls.CancelButton:RegisterCallback( Mouse.eLClick, CloseBuilder );

----------------------------------------------------------------
-- input: Shift+1 / Shift+2 apply a template; Esc closes the builder (Shift+T is in InGame.lua)
----------------------------------------------------------------
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg ~= KeyEvents.KeyDown then
		return false;
	end
	if not Controls.Builder:IsHidden() then
		if wParam == Keys.VK_ESCAPE then
			CloseBuilder();
		end
		return true;
	end
	if UI.ShiftKeyDown() and not UI.CtrlKeyDown() and not UI.AltKeyDown() and (wParam == 49 or wParam == 50) then
		return ApplyTemplate( wParam - 48 );
	end
	return false;
end );

----------------------------------------------------------------
-- events
----------------------------------------------------------------
BuildTypePullDown();
-- "Always show" never carries over: every game starts with the panel closed (user, 2026-11-05)
SetAlwaysShown( false );
Events.SerialEventUnitInfoDirty.Add( LekmodPTRefresh );
Events.UnitSelectionChanged.Add( function() LekmodPTRefresh(); end );
Events.SerialEventEnterCityScreen.Add( LekmodPTRefresh );
Events.SerialEventCityCreated.Add( function() if g_CityZonesShown then LekmodPTRefresh(); end end );
Events.SerialEventCityDestroyed.Add( function() if g_CityZonesShown then LekmodPTRefresh(); end end );
Events.SerialEventCityCaptured.Add( function() if g_CityZonesShown then LekmodPTRefresh(); end end );
Events.SerialEventCityInfoDirty.Add( function() if g_CityZonesShown and not LekmodPTDragging() then LekmodPTRefresh(); end end );
Events.SerialEventExitCityScreen.Add( LekmodPTRefresh );
Events.ActivePlayerTurnStart.Add( function()
	LekmodPTSync();
	LekmodPTRefresh();
end );
Events.GameplaySetActivePlayer.Add( function()
	CloseBuilder();
	LekmodPTSync();
end );
Events.LoadScreenClose.Add( function()
	local pPlayer = Players[Game.GetActivePlayer()];
	if pPlayer ~= nil and pPlayer.LekmodGetPromotionTemplate ~= nil then
		for combat in GameInfo.UnitCombatInfos() do
			for slot = 1, NUM_SLOTS do
				local values = { pPlayer:LekmodGetPromotionTemplate( combat.ID, slot - 1 ) };
				if values[MAX_PROMOS + 1] == 1 then
					g_AutoOn[combat.Type] = true;
				end
			end
		end
	end
	SetAlwaysShown( false );
	LekmodPTSync();
	LekmodPTRefresh();
end );
