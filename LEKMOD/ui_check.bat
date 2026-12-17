@ECHO off
pushd "%~dp0"
set patchfolder=%cd%
cd ..
REM LEKMOD (2026-12-17): EUI (Enhanced User Interface) is allowed again. When an EUI folder (UI_bc1...) sits next to
REM this one, every screen EUI has a file of (its .lua or .xml) is left to EUI, except the screens in LEKKEEP, which
REM carry game features (deal items, City-State actions, Lek Options and hotkeys, all ideology tenets reachable,
REM the menu background and the ui_check reminder). See :ui at the end.
set "LEKEUI="
for /d %%D in (UI_bc1*) do set "LEKEUI=%cd%\%%D"
set "LEKKEEP=TradeLogic SimpleDiploTrade DiploTrade CityStateDiploPopup OptionsMenu SocialPolicyPopup FrontEnd"
IF DEFINED LEKEUI echo EUI found: "%LEKEUI%". Lekmod Scion leaves EUI its own screens.
IF EXIST "%patchfolder%\Lua\UI\CityStatePersonalityHelper.lua" (
  copy /y "%patchfolder%\Lua\UI\CityStatePersonalityHelper.lua" "%patchfolder%\CityStatePersonalityHelper.lua.bak" > nul
)
IF EXIST "%patchfolder%\Lua\UI\LegalScreen.lua" (
  copy /y "%patchfolder%\Lua\UI\LegalScreen.lua" "%patchfolder%\LegalScreen.lua.bak" > nul
)
IF EXIST "%patchfolder%\Lua\UI\LegalScreen.xml" (
  copy /y "%patchfolder%\Lua\UI\LegalScreen.xml" "%patchfolder%\LegalScreen.xml.bak" > nul
)
DEL /q "%patchfolder%\Lua\UI\"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\AncientRuins\GoodyHutPopup.lua.ignore" "GoodyHutPopup.lua"
call :ui "ui\AncientRuins\GoodyHutPopup.xml.ignore" "GoodyHutPopup.xml"
call :ui "ui\AncientRuins\ChooseGoodyHutReward.lua.ignore" "ChooseGoodyHutReward.lua"
call :ui "ui\AncientRuins\ChooseGoodyHutReward.xml.ignore" "ChooseGoodyHutReward.xml"
call :ui "ui\Religion\ChooseReligionPopup.lua.ignore" "ChooseReligionPopup.lua"
call :ui "ui\Religion\ChooseReligionPopup.xml.ignore" "ChooseReligionPopup.xml"
call :ui "ui\Religion\ChoosePantheonPopup.lua.ignore" "ChoosePantheonPopup.lua"
call :ui "ui\Religion\ChoosePantheonPopup.xml.ignore" "ChoosePantheonPopup.xml"
call :ui "ui\Religion\ReligionOverview.lua.ignore" "ReligionOverview.lua"
call :ui "ui\Civilopedia\CivilopediaScreen.lua.ignore" "CivilopediaScreen.lua"
call :ui "ui\Civilopedia\CivilopediaScreen.xml.ignore" "CivilopediaScreen.xml"
call :ui "ui\LeagueOverview\LeagueOverview.lua.ignore" "LeagueOverview.lua"
call :ui "ui\Espionage\EspionageOverview.lua.ignore" "EspionageOverview.lua"
call :ui "ui\Espionage\EspionageOverview.xml.ignore" "EspionageOverview.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\CityBanners\CityBannerManager.lua.ignore" "CityBannerManager.lua"
call :ui "ui\CityBanners\CityBannerManager.xml.ignore" "CityBannerManager.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\CityStatePopup\CityStateDiploPopup.lua.ignore" "CityStateDiploPopup.lua"
call :ui "ui\CityStatePopup\CityStateDiploPopup.xml.ignore" "CityStateDiploPopup.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\CityView\CityView.lua.ignore" "CityView.lua"
call :ui "ui\CityView\CityView.xml.ignore" "CityView.xml"
call :ui "ui\CityView\CityView_small.xml.ignore" "CityView_small.xml"
call :ui "ui\CityView\ProductionPopup.lua.ignore" "ProductionPopup.lua"
call :ui "ui\CityView\ProductionPopup.xml.ignore" "ProductionPopup.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Core\CityStateStatusHelper.lua.ignore" "CityStateStatusHelper.lua"
call :ui "ui\Core\IconSupport.lua.ignore" "IconSupport.lua"
IF NOT DEFINED LEKEUI IF NOT EXIST "%patchfolder%\Lua\UI\IconSupport.lua" (
call :ui "ui\Core\IconSupport.lua" "IconSupport.lua"
)
REM --------------------------------------------------------------------------------------------------
call :ui "ui\CultureOverview\CultureOverview.lua.ignore" "CultureOverview.lua"
call :ui "ui\CultureOverview\CultureOverview.xml.ignore" "CultureOverview.xml"
call :ui "ui\CultureOverview\EconomicGeneralInfo.lua.ignore" "EconomicGeneralInfo.lua"
call :ui "ui\CultureOverview\EconomicGeneralInfo.xml.ignore" "EconomicGeneralInfo.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\FrontEnd\EULA.lua.ignore" "EULA.lua"
call :ui "ui\FrontEnd\FrontEnd.lua.ignore" "FrontEnd.lua"
call :ui "ui\FrontEnd\MainMenu.lua.ignore" "MainMenu.lua"
call :ui "ui\FrontEnd\MainMenu.xml.ignore" "MainMenu.xml"
call :ui "ui\FrontEnd\MultiplayerSelect.lua.ignore" "MultiplayerSelect.lua"
call :ui "ui\FrontEnd\MultiplayerSelect.xml.ignore" "MultiplayerSelect.xml"
call :ui "ui\FrontEnd\OtherMenu.lua.ignore" "OtherMenu.lua"
call :ui "ui\FrontEnd\OtherMenu.xml.ignore" "OtherMenu.xml"
call :ui "ui\FrontEnd\LoadScreen.lua.ignore" "LoadScreen.lua"
call :ui "ui\FrontEnd\LoadScreen.xml.ignore" "LoadScreen.xml"
REM LEKMOD (2026-11-29): base menu layouts with the logo at the top centre, as on the main menu
call :ui "ui\FrontEnd\SinglePlayer.xml.ignore" "SinglePlayer.xml"
call :ui "ui\FrontEnd\EULA.xml.ignore" "EULA.xml"
call :ui "ui\FrontEnd\ModsMenu.xml.ignore" "ModsMenu.xml"
call :ui "ui\FrontEnd\ModsMultiplayer.xml.ignore" "ModsMultiplayer.xml"
call :ui "ui\FrontEnd\ModsSinglePlayer.xml.ignore" "ModsSinglePlayer.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\GameSetup\UniqueBonuses.lua.ignore" "UniqueBonuses.lua"
call :ui "ui\GameSetup\GameSetupScreen.lua.ignore" "GameSetupScreen.lua"
call :ui "ui\GameSetup\SelectCivilization.lua.ignore" "SelectCivilization.lua"
call :ui "ui\GameSetup\SelectCivilization.xml.ignore" "SelectCivilization.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\GPList\GPList.lua.ignore" "GPList.lua"
call :ui "ui\GPList\GPList.xml.ignore" "GPList.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Improvements\WorldView.lua.ignore" "WorldView.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\LeaderHead\TradeLogic.lua.ignore" "TradeLogic.lua"
call :ui "ui\LeaderHead\SimpleDiploTrade.lua.ignore" "SimpleDiploTrade.lua"
call :ui "ui\LeaderHead\SimpleDiploTrade.xml.ignore" "SimpleDiploTrade.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Lobby\AdvancedSetup.lua.ignore" "AdvancedSetup.lua"
call :ui "ui\Lobby\JoiningRoom.lua.ignore" "JoiningRoom.lua"
call :ui "ui\Lobby\JoiningRoom.xml.ignore" "JoiningRoom.xml"
call :ui "ui\Lobby\LoadMenu.lua.ignore" "LoadMenu.lua"
call :ui "ui\Lobby\Lobby.lua.ignore" "Lobby.lua"
call :ui "ui\Lobby\Lobby.xml.ignore" "Lobby.xml"
call :ui "ui\Lobby\MPGameOptions.lua.ignore" "MPGameOptions.lua"
call :ui "ui\Lobby\MPGameSetupScreen.lua.ignore" "MPGameSetupScreen.lua"
call :ui "ui\Lobby\MPGameSetupScreen.xml.ignore" "MPGameSetupScreen.xml"
call :ui "ui\Lobby\StagingRoom.lua.ignore" "StagingRoom.lua"
call :ui "ui\Lobby\StagingRoom.xml.ignore" "StagingRoom.xml"
call :ui "ui\PlotMouseoverInclude.lua.ignore" "PlotMouseoverInclude.lua"
call :ui "ui\PlotHelpText.lua.ignore" "PlotHelpText.lua"
call :ui "ui\PlotHelpText.xml.ignore" "PlotHelpText.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\MilitaryOverview\MilitaryOverview.lua.ignore" "MilitaryOverview.lua"
call :ui "ui\MilitaryOverview\MilitaryOverview.xml.ignore" "MilitaryOverview.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\MiniMapPanel\MiniMapPanel.lua.ignore" "MiniMapPanel.lua"
call :ui "ui\MiniMapPanel\MiniMapPanel.xml.ignore" "MiniMapPanel.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\MPTurnPanel\MPTurnPanel.lua.ignore" "MPTurnPanel.lua"
call :ui "ui\MPTurnPanel\MPTurnPanel.xml.ignore" "MPTurnPanel.xml"
REM LEKMOD (2026-12-10): multiplayer player list without score, in lobby order
call :ui "ui\WorldView\MPList.lua.ignore" "MPList.lua"
call :ui "ui\WorldView\MPList.xml.ignore" "MPList.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\NotificationPanel\DiploCorner.lua.ignore" "DiploCorner.lua"
call :ui "ui\NotificationPanel\DiploCorner.xml.ignore" "DiploCorner.xml"
REM --------------------------------------------------------------------------------------------------
REM LEKMOD (2026-10-27): GenericPopup includes LekmodAnnexCityPopup (Raze on puppets); standard UI only
call :ui "ui\Popups\GenericPopup.lua.ignore" "GenericPopup.lua"
call :ui "ui\NotificationPanel\DiploList.lua.ignore" "DiploList.lua"
call :ui "ui\NotificationPanel\NotificationPanel.lua.ignore" "NotificationPanel.lua"
call :ui "ui\NotificationPanel\NotificationPanel.xml.ignore" "NotificationPanel.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Options\OptionsMenu.lua.ignore" "OptionsMenu.lua"
call :ui "ui\Options\OptionsMenu.xml.ignore" "OptionsMenu.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Replays\Demographics.lua.ignore" "Demographics.lua"
call :ui "ui\Replays\Demographics.xml.ignore" "Demographics.xml"
call :ui "ui\Replays\GameMenu.lua.ignore" "GameMenu.lua"
call :ui "ui\Replays\ReplayViewer.lua.ignore" "ReplayViewer.lua"
call :ui "ui\Replays\ReplayViewer.xml.ignore" "ReplayViewer.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\TechTree\TechPopup.lua.ignore" "TechPopup.lua"
call :ui "ui\TechTree\TechTree.lua.ignore" "TechTree.lua"
call :ui "ui\TechTree\TechTree.xml.ignore" "TechTree.xml"
call :ui "ui\TechTree\TechHelpInclude.lua.ignore" "TechHelpInclude.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\ToolTips\TechButtonInclude.lua.ignore" "TechButtonInclude.lua"
call :ui "ui\ToolTips\InfoTooltipInclude.lua.ignore" "InfoTooltipInclude.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\UnitFlagManager\UnitFlagManager.lua.ignore" "UnitFlagManager.lua"
call :ui "ui\UnitFlagManager\UnitFlagManager.xml.ignore" "UnitFlagManager.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\UnitList\UnitList.lua.ignore" "UnitList.lua"
call :ui "ui\UnitList\UnitList.xml.ignore" "UnitList.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\UnitPanel\EnemyUnitPanel.lua.ignore" "EnemyUnitPanel.lua"
call :ui "ui\UnitPanel\EnemyUnitPanel.xml.ignore" "EnemyUnitPanel.xml"
call :ui "ui\UnitPanel\EnemyUnitPanel_small.xml.ignore" "EnemyUnitPanel_small.xml"
call :ui "ui\UnitPanel\UnitPanel.lua.ignore" "UnitPanel.lua"
call :ui "ui\UnitPanel\UnitPanel.xml.ignore" "UnitPanel.xml"
call :ui "ui\UnitPanel\UnitPanel_small.xml.ignore" "UnitPanel_small.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\VotingSystem\CCVotePopup.lua.ignore" "CCVotePopup.lua"
call :ui "ui\VotingSystem\CCVotePopup.xml.ignore" "CCVotePopup.xml"
call :ui "ui\VotingSystem\NetworkKickedPopup.lua.ignore" "NetworkKickedPopup.lua"
call :ui "ui\VotingSystem\ProposalChartPopup.lua.ignore" "ProposalChartPopup.lua"
call :ui "ui\VotingSystem\ProposalChartPopup.xml.ignore" "ProposalChartPopup.xml"
call :ui "ui\VotingSystem\VictoryProgress.lua.ignore" "VictoryProgress.lua"
call :ui "ui\VotingSystem\VictoryProgress.xml.ignore" "VictoryProgress.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Bombardment.lua.ignore" "Bombardment.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\DiscussionDialog.lua.ignore" "DiscussionDialog.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\EndGameMenu.lua.ignore" "EndGameMenu.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Highlights.xml.ignore" "Highlights.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\InGame.lua.ignore" "InGame.lua"
call :ui "ui\ActionInfoPanel.lua.ignore" "ActionInfoPanel.lua"
call :ui "ui\ActionInfoPanel.xml.ignore" "ActionInfoPanel.xml"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\prophetreplace.lua.ignore" "prophetreplace.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\YieldIconManager.lua.ignore" "YieldIconManager.lua"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\TopPanel.lua.ignore" "TopPanel.lua"
REM --------------------------------------------------------------------------------------------------
REM --------------------------------------------------------------------------------------------------
REM LEKMOD (2026-11-26): plain copies of base-game screens that EUI replaces by file name. Without EUI they change nothing;
REM with EUI, :ui skips them (they exist so that a half-installed EUI never mixes its layouts with our scripts).
call :ui "ui\BaseGame\CityStateGreetingPopup.lua.ignore" "CityStateGreetingPopup.lua"
call :ui "ui\BaseGame\ConfirmCityTaskPopup.lua.ignore" "ConfirmCityTaskPopup.lua"
call :ui "ui\BaseGame\ConfirmCommandPopup.lua.ignore" "ConfirmCommandPopup.lua"
call :ui "ui\BaseGame\DiploList.xml.ignore" "DiploList.xml"
call :ui "ui\BaseGame\DiploTrade.lua.ignore" "DiploTrade.lua"
call :ui "ui\BaseGame\GameSetupScreen.xml.ignore" "GameSetupScreen.xml"
call :ui "ui\BaseGame\LeaderHeadRoot.lua.ignore" "LeaderHeadRoot.lua"
call :ui "ui\BaseGame\LeaderHeadRoot.xml.ignore" "LeaderHeadRoot.xml"
call :ui "ui\BaseGame\PlotHelpManager.lua.ignore" "PlotHelpManager.lua"
call :ui "ui\BaseGame\PlotHelpManager.xml.ignore" "PlotHelpManager.xml"
call :ui "ui\BaseGame\TechPopup.xml.ignore" "TechPopup.xml"
call :ui "ui\BaseGame\TopPanel.xml.ignore" "TopPanel.xml"
call :ui "ui\BaseGame\WorldView.xml.ignore" "WorldView.xml"
call :ui "ui\BaseGame\YieldIconManager.xml.ignore" "YieldIconManager.xml"
IF EXIST "%patchfolder%\CityStatePersonalityHelper.lua.bak" (
  copy /y "%patchfolder%\CityStatePersonalityHelper.lua.bak" "%patchfolder%\Lua\UI\CityStatePersonalityHelper.lua" > nul
  del "%patchfolder%\CityStatePersonalityHelper.lua.bak"
)
IF EXIST "%patchfolder%\LegalScreen.lua.bak" (
  copy /y "%patchfolder%\LegalScreen.lua.bak" "%patchfolder%\Lua\UI\LegalScreen.lua" > nul
  del "%patchfolder%\LegalScreen.lua.bak"
)
IF EXIST "%patchfolder%\LegalScreen.xml.bak" (
  copy /y "%patchfolder%\LegalScreen.xml.bak" "%patchfolder%\Lua\UI\LegalScreen.xml" > nul
  del "%patchfolder%\LegalScreen.xml.bak"
)
echo LekmodUiConfigured = true> "%patchfolder%\Lua\UI\LekmodUiConfigured.lua"
echo LekmodUiConfigured = true> "%patchfolder%\Lua\Utilities\LekmodUiConfigured.lua"
IF DEFINED LEKEUI echo LekmodEuiInstalled = true>> "%patchfolder%\Lua\UI\LekmodUiConfigured.lua"
IF DEFINED LEKEUI echo LekmodEuiInstalled = true>> "%patchfolder%\Lua\Utilities\LekmodUiConfigured.lua"
set "LEKMOD_FRONTEND=%patchfolder%\Lua\UI\FrontEnd.lua"
powershell -NoProfile -Command "$p=$env:LEKMOD_FRONTEND; if([IO.File]::Exists($p)){ $c=[IO.File]::ReadAllText($p); $n=$c.Replace('local LEKMOD_UI_CHECK_DONE = false','local LEKMOD_UI_CHECK_DONE = true'); if($n -ne $c){ [IO.File]::WriteAllText($p,$n) } }"
REM --------------------------------------------------------------------------------------------------
call :ui "ui\Popups\SocialPolicyPopup.lua.ignore" "SocialPolicyPopup.lua"
call :ui "ui\Popups\SocialPolicyPopup.xml.ignore" "SocialPolicyPopup.xml"
call :ui "ui\Popups\ChooseInternationalTradeRoutePopup.lua.ignore" "ChooseInternationalTradeRoutePopup.lua"
call :ui "ui\Popups\TradeRouteOverview.lua.ignore" "TradeRouteOverview.lua"
call :ui "ui\Popups\ChooseArchaeologyPopup.lua.ignore" "ChooseArchaeologyPopup.lua"
call :ui "ui\Popups\DiploRelationships.lua.ignore" "DiploRelationships.lua"
call :ui "ui\ToolTips\TradeRouteHelpers.lua.ignore" "TradeRouteHelpers.lua"
REM --------------------------------------------------------------------------------------------------
EXIT
REM --------------------------------------------------------------------------------------------------
REM :ui <template under Lua\tmp> <file name in Lua\UI>: copies the template, unless EUI is installed and has a file
REM of the same screen (name without extension and without "_small"), and the screen is not in LEKKEEP.
:ui
IF NOT DEFINED LEKEUI goto ui_copy
set "lekstem=%~n2"
call set "lekstem=%%lekstem:_small=%%"
for %%K in (%LEKKEEP%) do IF /I "%%K"=="%lekstem%" goto ui_copy
dir /s /b "%LEKEUI%\%lekstem%.lua" > nul 2>&1 && exit /b
dir /s /b "%LEKEUI%\%lekstem%.xml" > nul 2>&1 && exit /b
:ui_copy
copy /y "%patchfolder%\Lua\tmp\%~1" "%patchfolder%\Lua\UI\%~2" > nul
exit /b
