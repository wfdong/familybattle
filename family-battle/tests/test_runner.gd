extends Node

const RuleTests := preload("res://tests/unit/rule_tests.gd")
const TouchTests := preload("res://tests/unit/touch_tests.gd")
const SettingsTests := preload("res://tests/unit/settings_tests.gd")
const ReactionTests := preload("res://tests/unit/reaction_tests.gd")
const TicTacToeTests := preload("res://tests/unit/tic_tac_toe_tests.gd")
const NewGamesTests := preload("res://tests/integration/new_games_tests.gd")
const AirHockeyTests := preload("res://tests/unit/air_hockey_tests.gd")
const HockeyPhysicsTests := preload("res://tests/integration/hockey_physics_tests.gd")
const HockeySceneTests := preload("res://tests/integration/hockey_scene_tests.gd")
const SumoTests := preload("res://tests/unit/sumo_tests.gd")
const SumoPhysicsTests := preload("res://tests/integration/sumo_physics_tests.gd")
const FishingTests := preload("res://tests/unit/fishing_tests.gd")
const DuelSceneTests := preload("res://tests/integration/duel_scene_tests.gd")
const AiTests := preload("res://tests/unit/ai_tests.gd")
const AiSimulations := preload("res://tests/integration/ai_simulations.gd")
const AiStrategyReviewTests := preload("res://tests/integration/ai_strategy_review_tests.gd")
const AiSceneTests := preload("res://tests/integration/ai_scene_tests.gd")
const FamilySceneTests := preload("res://tests/integration/family_scene_tests.gd")
const FamilyPhysicsTests := preload("res://tests/integration/family_physics_tests.gd")
const FamilyRulesTests := preload("res://tests/unit/family_rules_tests.gd")
const TournamentFlowTests := preload("res://tests/integration/tournament_flow_tests.gd")
const TournamentSceneTests := preload("res://tests/integration/tournament_scene_tests.gd")
const PresentationTests := preload("res://tests/integration/presentation_tests.gd")
const GameplayFeedbackTests := preload("res://tests/integration/gameplay_feedback_tests.gd")
const CommercialReviewTests := preload("res://tests/integration/commercial_review_tests.gd")
const MonetisationTests := preload("res://tests/monetisation/monetisation_tests.gd")
const AppleProviderTests := preload("res://tests/monetisation/apple_provider_tests.gd")


const MockPurchaseProvider := preload("res://tests/monetisation/mock_purchase_provider.gd")
const SceneTests := preload("res://tests/integration/scene_tests.gd")

var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	# Scene tests use production navigation, which replaces the harness scene.
	reparent(tree.root)
	# Preserve V0.8 coverage for every game and cup under a verified test entitlement.
	var full_game := MockPurchaseProvider.new()
	full_game.verified = PurchaseProvider.Entitlement.FULL_GAME
	if not PurchaseManager.install_debug_provider(full_game):
		push_error("The full regression suite requires a Godot development build.")
		tree.quit(1)
		return
	RuleTests.run(_check)
	TouchTests.run(_check)
	SettingsTests.run(_check)
	ReactionTests.run(_check)
	TicTacToeTests.run(_check)
	AirHockeyTests.run(_check)
	HockeyPhysicsTests.run(_check)
	SumoTests.run(_check)
	SumoPhysicsTests.run(_check)
	FishingTests.run(_check)
	AiTests.run(_check)
	FamilyRulesTests.run(_check)
	FamilyPhysicsTests.run(_check)
	AiSimulations.run(_check)
	AiStrategyReviewTests.run(_check)
	await SceneTests.run(tree, _check)
	await NewGamesTests.run(tree, _check)
	await HockeySceneTests.run(tree, _check)
	await DuelSceneTests.run(tree, _check)
	await AiSceneTests.run(tree, _check)
	await FamilySceneTests.run(tree, _check)
	TournamentFlowTests.run(_check)
	await TournamentSceneTests.run(tree, _check)
	await PresentationTests.run(tree, _check)
	await GameplayFeedbackTests.run(tree, _check)
	await CommercialReviewTests.run(tree, _check)
	await MonetisationTests.run(tree, _check)
	await AppleProviderTests.run(tree, _check)


	print("TEST SUMMARY: %d passed, %d failed" % [_passed, _failed])
	tree.quit(0 if _failed == 0 else 1)


func _check(description: String, condition: bool) -> void:
	if condition:
		_passed += 1
		print("PASS  ", description)
	else:
		_failed += 1
		printerr("FAIL  ", description)
