#include "CvGameCoreDLLPCH.h"
#include "CvPlot.h"
#include "CvCity.h"
#include "CvUnit.h"
#include "CvGlobals.h"
#include "CvUnitMovement.h"
#include "CvGameCoreUtils.h"

// Amphibious: which side of an embark/disembark a plot is on (walk-water counts as land)
static bool IsLandLikeForEmbark(const CvPlot* pPlot)
{
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
	return !pPlot->isWater() || pPlot->IsAllowsWalkWater();
#else
	return !pPlot->isWater();
#endif
}

//	---------------------------------------------------------------------------
void CvUnitMovement::GetCostsForMove(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot, int iBaseMoves, int& iRegularCost, int& iRouteCost, int& iRouteFlatCost)
{
	CvPlayerAI& kPlayer = GET_PLAYER(pUnit->getOwner());
	CvPlayerTraits* pTraits = kPlayer.GetPlayerTraits();
	bool bFasterAlongRiver = pTraits->IsFasterAlongRiver();
#ifdef LEKMOD_SPECS_2026_12_12
	// Songhai (patch 3): crossing a river no longer ends movement, but moving between river tiles costs the normal terrain cost
	// (was 1); before patch 3 the v35.4 rule stays
	const bool bRiverTilesCostOne = bFasterAlongRiver && LekmodPatchLevel() < 3;
#else
	const bool bRiverTilesCostOne = bFasterAlongRiver;
#endif
	bool bFasterInHills = pTraits->IsFasterInHills();
#ifdef LEKMOD_CIV_TRAIT_FLAGS
	if (bFasterInHills && pUnit->IsCombatUnit() && pTraits->IsLekmodFasterInHillsCiviliansOnly())
		bFasterInHills = false;
#endif
	bool bIgnoreTerrainCost = pUnit->ignoreTerrainCost();
	//int iBaseMoves = pUnit->baseMoves(isWater()?DOMAIN_SEA:NO_DOMAIN);
	TeamTypes eUnitTeam = pUnit->getTeam();
	CvTeam& kUnitTeam = GET_TEAM(eUnitTeam);
	int iMoveDenominator = GC.getMOVE_DENOMINATOR();
	bool bRiverCrossing = pFromPlot->isRiverCrossing(directionXY(pFromPlot, pToPlot));
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
	// Pontoon/shallows are the crossing. A coastal river edge must not burn all MP
	// (that forces a stop on the first land tile and blocks 1UPT pass-through).
	if (bRiverCrossing && (pFromPlot->IsAllowsWalkWater() || pToPlot->IsAllowsWalkWater()))
	{
		bRiverCrossing = false;
	}
#endif
	FeatureTypes eFeature = pToPlot->getFeatureType();
	CvFeatureInfo* pFeatureInfo = (eFeature > NO_FEATURE) ? GC.getFeatureInfo(eFeature) : 0;
	TerrainTypes eTerrain = pToPlot->getTerrainType();
	CvTerrainInfo* pTerrainInfo = (eTerrain > NO_TERRAIN) ? GC.getTerrainInfo(eTerrain) : 0;
	
	
	


	if(bIgnoreTerrainCost || (bRiverTilesCostOne && pToPlot->isRiver() && pFromPlot->isRiver()) || (bFasterInHills && pToPlot->isHills()))
	{
		iRegularCost = 1;
	}
	else
	{
		iRegularCost = ((eFeature == NO_FEATURE) ? (pTerrainInfo ? pTerrainInfo->getMovementCost() : 0) : (pFeatureInfo ? pFeatureInfo->getMovementCost() : 0));

		// Hill cost, except for when a City is present here, then it just counts as flat land
		if((PlotTypes)pToPlot->getPlotType() == PLOT_HILLS && !pToPlot->isCity())
		{
			iRegularCost += GC.getHILLS_EXTRA_MOVEMENT();
		}

		if(iRegularCost > 0)
		{
			iRegularCost = std::max(1, (iRegularCost - pUnit->getExtraMoveDiscount()));
		}

		
	}

	// Is a unit's movement consumed for entering rough terrain?
	if ((pToPlot->isRoughGround() && pUnit->IsRoughTerrainEndsTurn()) || (!(bIgnoreTerrainCost || bFasterAlongRiver) && bRiverCrossing))
	{
		iRegularCost = INT_MAX;
	}
	else
	{
		iRegularCost *= iMoveDenominator;

		if(pToPlot->isHills() && pUnit->isHillsDoubleMove())
		{
			iRegularCost /= 2;
		}

		else if((eFeature == NO_FEATURE) ? pUnit->isTerrainDoubleMove(eTerrain) : pUnit->isFeatureDoubleMove(eFeature))
		{
			iRegularCost /= 2;
		}

		if(pToPlot->isHills() && pUnit->getHillsMovementDiscountPercent() > 0)
		{
			iRegularCost = iRegularCost * (100 - pUnit->getHillsMovementDiscountPercent()) / 100;
		}
#ifdef LEKMOD_CIV_PROMOTION_EFFECTS_J
		// Comanche Riders (flat land), Tunisian Privateer (Coast)
		const int iLekmodMoveCostMod = pUnit->GetLekmodMoveCostMod(pToPlot);
		if (iLekmodMoveCostMod != 0)
			iRegularCost = std::max(1, iRegularCost * (100 + iLekmodMoveCostMod) / 100);
#endif
	}

	if(pFromPlot->isValidRoute(pUnit) && pToPlot->isValidRoute(pUnit) && (kUnitTeam.isBridgeBuilding() || !bRiverCrossing))
	{
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
		RouteTypes eFromPlotRoute = pFromPlot->GetEffectiveRouteType(pUnit);
		RouteTypes eToPlotRoute = pToPlot->GetEffectiveRouteType(pUnit);
#else
		RouteTypes eFromPlotRoute = pFromPlot->getRouteType();
		RouteTypes eToPlotRoute = pToPlot->getRouteType();
#endif
		if (pTraits->IsMoveFriendlyWoodsAsRoad())
		{
			if (eFromPlotRoute == NO_ROUTE)
				eFromPlotRoute = ROUTE_ROAD;
			if (eToPlotRoute == NO_ROUTE)
				eToPlotRoute = ROUTE_ROAD;
		}
		CvRouteInfo* pFromRouteInfo = GC.getRouteInfo(eFromPlotRoute);

		CvAssert(pFromRouteInfo != NULL);

		int iFromMovementCost = (pFromRouteInfo != NULL)? pFromRouteInfo->getMovementCost() : 0;
		int iFromFlatMovementCost = (pFromRouteInfo != NULL)? pFromRouteInfo->getFlatMovementCost() : 0;

		CvRouteInfo* pRouteInfo = GC.getRouteInfo(eToPlotRoute);

		CvAssert(pRouteInfo != NULL);

		int iMovementCost = (pRouteInfo != NULL)? pRouteInfo->getMovementCost() : 0;
		int iFlatMovementCost = (pRouteInfo != NULL)? pRouteInfo->getFlatMovementCost() : 0;



		iRouteCost = std::max(iFromMovementCost + kUnitTeam.getRouteChange(eFromPlotRoute), iMovementCost + kUnitTeam.getRouteChange(eToPlotRoute));

		iRouteFlatCost = std::max(iFromFlatMovementCost * iBaseMoves, iFlatMovementCost * iBaseMoves);
	}
	else if (pTraits->IsMoveFriendlyWoodsAsRoad() && pUnit->getOwner() == pToPlot->getOwner() && (eFeature == FEATURE_FOREST || eFeature == FEATURE_JUNGLE))
	{
		CvRouteInfo* pRoadInfo = GC.getRouteInfo(ROUTE_ROAD);
		iRouteCost = pRoadInfo->getMovementCost() + kUnitTeam.getRouteChange(ROUTE_ROAD);

		iRouteFlatCost = pRoadInfo->getFlatMovementCost() * iBaseMoves;
	}
	else
	{
		iRouteCost = INT_MAX;
		iRouteFlatCost = INT_MAX;
	}

	if(pUnit->getDomainType() == DOMAIN_SEA && pToPlot->IsAllowsSailLand())
	{ // from Izy
#ifdef LEKMOD_CANAL_PROJECT
			iRegularCost = iMoveDenominator * LEKMOD_CANAL_NAVAL_MOVE_COST;
#else
			iRegularCost = iMoveDenominator*3;
#endif
			iRouteCost = iRegularCost;
			iRouteFlatCost = iRegularCost;
	}
	if(pUnit->getDomainType() == DOMAIN_LAND && pToPlot->IsAllowsSailLand() && (!bIgnoreTerrainCost))
	{ 
			iRegularCost = iMoveDenominator;
			iRouteCost = iRegularCost;
			iRouteFlatCost = iRegularCost;
	}
}

//	---------------------------------------------------------------------------
int CvUnitMovement::MovementCost(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot, int iBaseMoves, int iMaxMoves, int iMovesRemaining /*= 0*/)
{
	int iRegularCost;
	int iRouteCost;
	int iRouteFlatCost;

	CvAssertMsg(pToPlot->getTerrainType() != NO_TERRAIN, "TerrainType is not assigned a valid value");

	if(ConsumesAllMoves(pUnit, pFromPlot, pToPlot))
	{
		if (iMovesRemaining > 0)
			return iMovesRemaining;
		else
			return iMaxMoves;
	}
	else if(CostsOnlyOne(pUnit, pFromPlot, pToPlot))
	{
		return GC.getMOVE_DENOMINATOR();
	}
	else if(IsSlowedByZOC(pUnit, pFromPlot, pToPlot))
	{
		if (iMovesRemaining > 0)
			return iMovesRemaining;
		else
			return iMaxMoves;
	}

	// Flat embark/disembark cost with MaxMovesAfterDomainChange cap (ZOC already handled above)
	if (IsLandLikeForEmbark(pToPlot) != IsLandLikeForEmbark(pFromPlot) && pUnit->CanEverEmbark())
	{
		bool bFlatCost = (!IsLandLikeForEmbark(pToPlot) && pUnit->IsEmbarkFlatCost()) ||
		                 (IsLandLikeForEmbark(pToPlot) && pUnit->IsDisembarkFlatCost());
		if (bFlatCost)
		{
			// Costs 1 MP, but leaves at most iMaxAfter MP afterwards (was off by one: left 0 MP)
			int iMaxAfter = pUnit->GetMaxMovesAfterDomainChange();
			int iCost = GC.getMOVE_DENOMINATOR();
			if (iMaxAfter > 0 && iMovesRemaining - iCost > iMaxAfter * GC.getMOVE_DENOMINATOR())
				iCost = iMovesRemaining - iMaxAfter * GC.getMOVE_DENOMINATOR();
			return iCost;
		}
	}

	GetCostsForMove(pUnit, pFromPlot, pToPlot, iBaseMoves, iRegularCost, iRouteCost, iRouteFlatCost);

	return std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost)));
}

//	---------------------------------------------------------------------------
int CvUnitMovement::MovementCostNoZOC(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot, int iBaseMoves, int iMaxMoves, int iMovesRemaining /*= 0*/)
{
	int iRegularCost;
	int iRouteCost;
	int iRouteFlatCost;

	CvAssertMsg(pToPlot->getTerrainType() != NO_TERRAIN, "TerrainType is not assigned a valid value");

	if(ConsumesAllMoves(pUnit, pFromPlot, pToPlot))
	{
		if (iMovesRemaining > 0)
			return iMovesRemaining;
		else
			return iMaxMoves;
	}
	else if(CostsOnlyOne(pUnit, pFromPlot, pToPlot))
	{
		return GC.getMOVE_DENOMINATOR();
	}

	// Flat embark/disembark cost with MaxMovesAfterDomainChange cap
	if (IsLandLikeForEmbark(pToPlot) != IsLandLikeForEmbark(pFromPlot) && pUnit->CanEverEmbark())
	{
		bool bFlatCost = (!IsLandLikeForEmbark(pToPlot) && pUnit->IsEmbarkFlatCost()) ||
		                 (IsLandLikeForEmbark(pToPlot) && pUnit->IsDisembarkFlatCost());
		if (bFlatCost)
		{
			// Costs 1 MP, but leaves at most iMaxAfter MP afterwards (was off by one: left 0 MP)
			int iMaxAfter = pUnit->GetMaxMovesAfterDomainChange();
			int iCost = GC.getMOVE_DENOMINATOR();
			if (iMaxAfter > 0 && iMovesRemaining - iCost > iMaxAfter * GC.getMOVE_DENOMINATOR())
				iCost = iMovesRemaining - iMaxAfter * GC.getMOVE_DENOMINATOR();
			return iCost;
		}
	}

	GetCostsForMove(pUnit, pFromPlot, pToPlot, iBaseMoves, iRegularCost, iRouteCost, iRouteFlatCost);

	return std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost)));
}

//	---------------------------------------------------------------------------
bool CvUnitMovement::ConsumesAllMoves(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot)
{

	

	if(!pToPlot->isRevealed(pUnit->getTeam()) && pUnit->isHuman())
	{
		return true;
	}

#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
	// Walk-water is land-like for movement. Use plot state only (not isEmbarked) so pathfinding
	// mid-route matches after a virtual disembark onto pontoon/shallows.
	if (pUnit->CanEverEmbark() && !pUnit->IsHoveringUnit() && !pUnit->canMoveAllTerrain())
	{
		const bool bFromLandLike = !pFromPlot->isWater() || pFromPlot->IsAllowsWalkWater();
		const bool bToLandLike = !pToPlot->isWater() || pToPlot->IsAllowsWalkWater();

		if (bFromLandLike != bToLandLike)
		{
			// Denmark: open water -> true land OR walk-water costs 1 MP
			if (bToLandLike && !bFromLandLike && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsEmbarkedToLandFlatCost())
			{
				return false;
			}
#ifdef LEKMOD_TRAIT_CIVILIAN_EMBARK_ONE_MOVE
			// Civilian embark (land/walk-water -> open water) costs 1 MP; military burns all
			if (!bToLandLike && bFromLandLike && !pUnit->IsCombatUnit() &&
				GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsCiviliansEmbarkOneMove())
			{
				return false;
			}
#endif
			// Amphibious: flat embark/disembark cost (the cost itself is set in MovementCost)
			if (!bToLandLike && pUnit->IsEmbarkFlatCost())
				return false;
			if (bToLandLike && pUnit->IsDisembarkFlatCost())
				return false;
			return true;
		}

		// Same land-like state on both sides (e.g. pontoon <-> pontoon / land): not an embark transition
		if (pFromPlot->IsAllowsWalkWater() || pToPlot->IsAllowsWalkWater())
		{
			return false;
		}
	}
#else
	if (!pUnit->isEmbarked() && (pToPlot->IsAllowsWalkWater() || pFromPlot->IsAllowsWalkWater()))
	{
		return false;
	}
#endif


	if(!pFromPlot->isValidDomainForLocation(*pUnit))
	{
		// If we are a land unit that can embark, then do further tests.
		if(pUnit->getDomainType() != DOMAIN_LAND || pUnit->IsHoveringUnit() || pUnit->canMoveAllTerrain() || !pUnit->CanEverEmbark())
			return true;
	}

#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
	const bool bFromWaterForEmbark = pFromPlot->isWater() && !pFromPlot->IsAllowsWalkWater();
	const bool bToWaterForEmbark = pToPlot->isWater() && !pToPlot->IsAllowsWalkWater();
	if (bFromWaterForEmbark != bToWaterForEmbark && pUnit->CanEverEmbark())
#else
	if(pToPlot->isWater() != pFromPlot->isWater() && pUnit->CanEverEmbark())
#endif

	{
		//
		
		// Denmark: open water -> land/walk-water does not burn all MP
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
		if (bFromWaterForEmbark && !bToWaterForEmbark && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsEmbarkedToLandFlatCost())
#else
		if (!pToPlot->isWater() && pFromPlot->isWater() && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsEmbarkedToLandFlatCost())
#endif
		{
			return false;
		}

		// Promotion-based flat embark/disembark cost (ZOC still applies)
		if (pToPlot->isWater() && pUnit->IsEmbarkFlatCost())
			return false;
		if (!pToPlot->isWater() && pUnit->IsDisembarkFlatCost())
			return false;

#ifdef LEKMOD_TRAIT_CIVILIAN_EMBARK_ONE_MOVE
    // New: Civilian embark does not consume all moves if trait present
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
    if (bToWaterForEmbark && !bFromWaterForEmbark)
#else
    if (pToPlot->isWater() && !pFromPlot->isWater())
#endif
    {
        if (!pUnit->IsCombatUnit() && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsCiviliansEmbarkOneMove())
        {
            return false;
        }
    }
#endif

		
		
		if(!pUnit->canMoveAllTerrain())
		{
			return true;
		}
	}
	

	return false;
}

//	---------------------------------------------------------------------------
bool CvUnitMovement::CostsOnlyOne(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot)
{
	
	if(!pToPlot->isValidDomainForAction(*pUnit))
	{
		// If we are a land unit that can embark, then do further tests.
		if(pUnit->getDomainType() != DOMAIN_LAND || pUnit->IsHoveringUnit() || pUnit->canMoveAllTerrain() || !pUnit->CanEverEmbark())
			return true;
	}

	CvAssert(!pUnit->IsImmobile());

	
	if(pUnit->flatMovementCost() || pUnit->getDomainType() == DOMAIN_AIR)
	{
		return true;
	}

	// Denmark UA: open water -> land or walk-water costs 1 MP.
	// Do not gate on isEmbarked() — pathfinder evaluates mid-route segments.
	if (pUnit->CanEverEmbark() && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsEmbarkedToLandFlatCost())
	{
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
		const bool bFromWaterForEmbark = pFromPlot->isWater() && !pFromPlot->IsAllowsWalkWater();
		const bool bToLandLike = !pToPlot->isWater() || pToPlot->IsAllowsWalkWater();
		if (bFromWaterForEmbark && bToLandLike)
		{
			return true;
		}
#else
		if (!pToPlot->isWater() && pFromPlot->isWater())
		{
			return true;
		}
#endif
	}
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
	// Embark from walk-water onto open water: civilian one-move trait (plot-based; ignore isEmbarked
	// so pathfinding after a virtual disembark still costs 1 MP for civilians).
#ifdef LEKMOD_TRAIT_CIVILIAN_EMBARK_ONE_MOVE
	if (!pToPlot->IsAllowsWalkWater() && pToPlot->isWater() && pFromPlot->IsAllowsWalkWater() &&
		pUnit->CanEverEmbark() && !pUnit->IsCombatUnit() &&
		GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsCiviliansEmbarkOneMove())
	{
		return true;
	}
#endif
#endif
#ifdef LEKMOD_TRAIT_CIVILIAN_EMBARK_ONE_MOVE
    // New: Only civilian units embarking cost 1 move
#if defined(LEKMOD_WATER_WALK_IMPROVEMENT_RULES)
    if (pToPlot->isWater() && !pToPlot->IsAllowsWalkWater() && !pFromPlot->isWater() && pUnit->CanEverEmbark())
#else
    if (pToPlot->isWater() && !pFromPlot->isWater() && pUnit->CanEverEmbark())
#endif
    {
        if (!pUnit->IsCombatUnit() && GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->IsCiviliansEmbarkOneMove())
        {
            return true;
        }
    }
#endif

	return false;
}

//	--------------------------------------------------------------------------------
bool CvUnitMovement::IsSlowedByZOC(const CvUnit* pUnit, const CvPlot* pFromPlot, const CvPlot* pToPlot)
{
	if (pUnit->IsIgnoreZOC() || CostsOnlyOne(pUnit, pFromPlot, pToPlot))
	{
		return false;
	}

	// Zone of Control
	if(GC.getZONE_OF_CONTROL_ENABLED() > 0)
	{
		IDInfo* pAdjUnitNode;
		CvUnit* pLoopUnit;

		int iFromPlotX = pFromPlot->getX();
		int iFromPlotY = pFromPlot->getY();
		int iToPlotX = pToPlot->getX();
		int iToPlotY = pToPlot->getY();
		TeamTypes unit_team_type     = pUnit->getTeam();
		DomainTypes unit_domain_type = pUnit->getDomainType();
		bool bIsVisibleEnemyUnit     = pToPlot->isVisibleEnemyUnit(pUnit);
		CvTeam& kUnitTeam = GET_TEAM(unit_team_type);

		for(int iDirection0 = 0; iDirection0 < NUM_DIRECTION_TYPES; iDirection0++)
		{
			CvPlot* pAdjPlot = plotDirection(iFromPlotX, iFromPlotY, ((DirectionTypes)iDirection0));
			if(NULL != pAdjPlot)
			{
				// check city zone of control

				if (pAdjPlot->isEnemyCity(*pUnit) && (pAdjPlot->isRevealed(pUnit->getTeam()) || pUnit->plot() == pFromPlot))
				{
					// Loop through plots adjacent to the enemy city and see if it's the same as our unit's Destination Plot
					for(int iDirection = 0; iDirection < NUM_DIRECTION_TYPES; iDirection++)
					{
						CvPlot* pEnemyAdjPlot = plotDirection(pAdjPlot->getX(), pAdjPlot->getY(), ((DirectionTypes)iDirection));
						if(NULL != pEnemyAdjPlot)
						{
							// Destination adjacent to enemy city?
							if(pEnemyAdjPlot->getX() == iToPlotX && pEnemyAdjPlot->getY() == iToPlotY)
							{
								return true;
							}
						}
					}
				}
#ifdef LEKMOD_CITADEL_NAVAL_ZOC
				// An enemy Citadel (improvement that damages adjacent enemies) exerts ZoC on naval units, like a city
				if (unit_domain_type == DOMAIN_SEA && pAdjPlot->getImprovementType() != NO_IMPROVEMENT && !pAdjPlot->IsImprovementPillaged()
#ifdef LEKMOD_PATCH_LEVEL_SWITCH
					&& LekmodPatchLevel() >= 3 // a patch 3 rule (Great General and Citadel)
#endif
					&& (pAdjPlot->isRevealed(pUnit->getTeam()) || pUnit->plot() == pFromPlot))
				{
					CvImprovementEntry* pkCitadel = GC.getImprovementInfo(pAdjPlot->getImprovementType());
					const PlayerTypes eCitadelOwner = pAdjPlot->getOwner();
					if (pkCitadel && pkCitadel->GetNearbyEnemyDamage() > 0 && eCitadelOwner != NO_PLAYER && kUnitTeam.isAtWar(GET_PLAYER(eCitadelOwner).getTeam()))
					{
						// Destination adjacent to the Citadel too?
						if (plotDistance(pAdjPlot->getX(), pAdjPlot->getY(), iToPlotX, iToPlotY) == 1)
						{
							return true;
						}
					}
				}
#endif
				if (!pAdjPlot->isVisible(pUnit->getTeam()) && pUnit->plot() != pFromPlot)
					continue;

				pAdjUnitNode = pAdjPlot->headUnitNode();
				// Loop through all units to see if there's an enemy unit here
				while(pAdjUnitNode != NULL)
				{
					if((pAdjUnitNode->eOwner >= 0) && pAdjUnitNode->eOwner < MAX_PLAYERS)
					{
						pLoopUnit = (GET_PLAYER(pAdjUnitNode->eOwner).getUnit(pAdjUnitNode->iID));
					}
					else
					{
						pLoopUnit = NULL;
					}

					pAdjUnitNode = pAdjPlot->nextUnitNode(pAdjUnitNode);

					if(!pLoopUnit) continue;

					if (pLoopUnit->isDelayedDeath())
						continue;


					TeamTypes unit_loop_team_type = pLoopUnit->getTeam();

					if(pLoopUnit->isInvisible(unit_team_type,false)) continue;

					// Combat unit?
					if(!pLoopUnit->IsCombatUnit())
					{
						continue;
					}

					// At war with this unit's team?
					if(unit_loop_team_type == BARBARIAN_TEAM || kUnitTeam.isAtWar(unit_loop_team_type))
					{

						// Same Domain?

						DomainTypes loop_unit_domain_type = pLoopUnit->getDomainType();
						if(loop_unit_domain_type != unit_domain_type)
						{
							// this is valid
#ifdef LEKMOD_NO_NAVAL_ZOC_VS_LAND
							// Ships only exert ZoC on land units that move on open water (embarked); never on land or walk-water
							if(loop_unit_domain_type == DOMAIN_SEA && unit_domain_type && ((pToPlot->isWater() && !pToPlot->IsAllowsWalkWater())
#ifdef LEKMOD_PATCH_LEVEL_SWITCH
								|| LekmodPatchLevel() < 2 // a patch 2 rule: before it, ships exert ZoC on land units everywhere (v35.4)
#endif
								))
#else
							if(loop_unit_domain_type == DOMAIN_SEA && unit_domain_type)
#endif
							{
								// continue on
							}
							else
							{
								continue;
							}
						}

						// Embarked?
						if(unit_domain_type == DOMAIN_LAND && pLoopUnit->isEmbarked())
						{
							continue;
						}
#ifdef LEKMOD_POST_CHANGES
						// Expanded ZOC: any move away from a tile next to this unit ends the move (an attack is not a move)
						if(!bIsVisibleEnemyUnit && pLoopUnit->IsLekmodExpandedZOC())
						{
							return true;
						}
#endif

						// Loop through plots adjacent to the enemy unit and see if it's the same as our unit's Destination Plot
						for(int iDirection2 = 0; iDirection2 < NUM_DIRECTION_TYPES; iDirection2++)
						{
							CvPlot* pEnemyAdjPlot = plotDirection(pAdjPlot->getX(), pAdjPlot->getY(), ((DirectionTypes)iDirection2));
							if(!pEnemyAdjPlot)
							{
								continue;
							}

							// Don't check Enemy Unit's plot
							if(!bIsVisibleEnemyUnit)
							{
								// Destination adjacent to enemy unit?
								if(pEnemyAdjPlot->getX() == iToPlotX && pEnemyAdjPlot->getY() == iToPlotY)
								{
									return true;
								}
							}
						}
					}
				}
			}
		}
	}
	return false;
}
