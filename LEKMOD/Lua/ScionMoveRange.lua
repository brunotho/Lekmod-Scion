-- LEKMOD (user, 2026-12-18): Lek Options "Always show where a unit can move" (UiMoveRangeAlways, off by default).
-- The game shows the tiles a unit can reach this turn only after Move (M); with the setting on they show whenever one of
-- your units is selected. Uses the game's own drawing (Events.ShowMovementRange -> WorldView's MovementRangeBorder).
-- Its own context (loaded by InGame.lua) so that it also works with EUI.

local g_Options = Modding.OpenUserData( "Enhanced User Interface Options", 1 );
local g_bShown = false;      -- we drew the range (so we clear it when it is no longer wanted)
local g_bDirty = false;

local function IsOn()
	local v = nil;
	local base = nil;
	pcall( function() v = g_Options.GetValue( "UiMoveRangeAlways" ); base = g_Options.GetValue( "UiBaseUI" ); end );
	-- (user, 2026-12-20) part of Base UI: while Base UI is ticked (unset = ticked) the setting counts as off
	return v ~= nil and v ~= 0 and base == 0;
end

local function Clear()
	if g_bShown then
		g_bShown = false;
		-- only while selecting: in the Move, Attack, ... modes the game draws (and clears) these itself
		if UI.GetInterfaceMode() == InterfaceModeTypes.INTERFACEMODE_SELECTION then
			Events.ClearHexHighlightStyle( "MovementRangeBorder" );
			Events.ClearHexHighlightStyle( "AMRBorder" );
		end
	end
end

local function Refresh()
	if UI.GetInterfaceMode() ~= InterfaceModeTypes.INTERFACEMODE_SELECTION then
		g_bShown = false;   -- another mode owns the highlights now
		return;
	end
	local unit = UI.GetHeadSelectedUnit();
	if not IsOn() or unit == nil or unit:GetOwner() ~= Game.GetActivePlayer() or unit:MovesLeft() <= 0 then
		Clear();
		return;
	end
	Events.ShowMovementRange( Game.GetActivePlayer(), unit:GetID() );
	g_bShown = true;
end

-- the game sends several of these events for one change; draw once, on the next frame (also after the game's own
-- InterfaceModeChanged handler, which clears the highlights when Move mode ends)
local function MarkDirty()
	if not g_bDirty then
		g_bDirty = true;
		ContextPtr:SetUpdate( function()
			ContextPtr:ClearUpdate();
			g_bDirty = false;
			Refresh();
		end );
	end
end

-- WorldView's right-click handler clears all highlights when it sends a move (or a click on the unit's own tile);
-- it calls this right after, so the range is drawn again in the same frame: from where the unit still stands until
-- the move arrives and the next event redraws it from the new tile (user 2026-12-18: the range blinked out on each
-- step, and a right-click on the unit itself left it hidden until the unit was selected again)
LuaEvents.MoveRangeRedraw.Add( Refresh );
-- the game clears the range itself on some moves
Events.ClearUnitMoveHexRange.Add( MarkDirty );

Events.UnitSelectionChanged.Add( MarkDirty );
Events.InterfaceModeChanged.Add( MarkDirty );
Events.SerialEventUnitInfoDirty.Add( MarkDirty );
Events.UnitMoveQueueChanged.Add( MarkDirty );
Events.ActivePlayerTurnStart.Add( MarkDirty );
Events.GameOptionsChanged.Add( MarkDirty );
LuaEvents.MoveRangeChanged.Add( MarkDirty );
