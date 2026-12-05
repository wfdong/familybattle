class_name AccessPolicy
extends RefCounted

const FREE_GAMES := [&"tap_battle", &"air_hockey", &"tic_tac_toe", &"fishing_battle"]
const FULL_GAME_ADDITIONS := [&"reaction_battle", &"sumo_battle"]
const FULL := PurchaseProvider.Entitlement.FULL_GAME


static func can_access_game(game_id: StringName, registry: GameRegistry, entitlement: int) -> bool:
	var definition := registry.find(game_id)
	return definition != null and definition.availability == GameDefinition.Availability.PLAYABLE \
		and (game_id in FREE_GAMES or (entitlement == FULL and game_id in FULL_GAME_ADDITIONS))


static func can_access_game_mode(game_id: StringName, mode: GameMode.Kind, registry: GameRegistry,
		entitlement: int) -> bool:
	return can_access_game(game_id, registry, entitlement) and registry.find(game_id).supports(mode)


static func can_access_cup(cup: int, entitlement: int) -> bool:
	if cup == TournamentConfig.Cup.QUICK:
		return true
	return entitlement == FULL and cup in [TournamentConfig.Cup.FAMILY, TournamentConfig.Cup.GRAND]


static func eligible_tournament_games(cup: int, mode: GameMode.Kind, registry: GameRegistry,
		entitlement: int) -> PackedStringArray:
	var eligible := PackedStringArray()
	if not can_access_cup(cup, entitlement):
		return eligible
	for definition in registry.all():
		if definition.id not in eligible and can_access_game_mode(definition.id, mode, registry, entitlement) \
				and ResourceLoader.exists(definition.scene_path, "PackedScene"):
			eligible.append(definition.id)
	return eligible


static func can_resume_tournament(cup: TournamentSession, registry: GameRegistry, entitlement: int) -> bool:
	if cup == null or not can_access_cup(cup.config.cup, entitlement):
		return false
	for game_id in cup.games():
		if not can_access_game_mode(StringName(game_id), cup.config.mode, registry, entitlement):
			return false
	return true


static func locked_content(entitlement: int) -> Dictionary:
	if entitlement == FULL:
		return {"games": [], "cups": []}
	return {"games": FULL_GAME_ADDITIONS.duplicate(),
		"cups": [TournamentConfig.Cup.FAMILY, TournamentConfig.Cup.GRAND]}
