class_name FishingRules
extends RefCounted

enum State { READY, COUNTDOWN, PLAYING, PAUSED, FINISHED }

const C := preload("res://games/fishing_battle/fishing_config.gd")
const Player := GameSession.Player

var state := State.READY
var elapsed := 0
var countdown := C.START_USEC
var one := FishingPlayer.new()
var two := FishingPlayer.new()
var _paused_state := State.READY


func start(match_seed: int) -> bool:
	if state != State.READY:
		return false
	one = FishingPlayer.new(match_seed)
	two = FishingPlayer.new(match_seed)
	state = State.COUNTDOWN
	return true


func advance(delta: int) -> void:
	if delta <= 0:
		return
	if state == State.COUNTDOWN:
		var used := mini(delta, countdown)
		countdown -= used
		delta -= used
		if countdown != 0:
			return
		state = State.PLAYING
	if state != State.PLAYING:
		return

	elapsed = mini(elapsed + delta, C.MATCH_USEC)
	var playable_time := mini(elapsed, C.MATCH_USEC - 1)
	one.advance(playable_time)
	two.advance(playable_time)
	if elapsed == C.MATCH_USEC:
		one.state = FishingPlayer.State.FINISHED
		two.state = FishingPlayer.State.FINISHED
		state = State.FINISHED


func act(player: GameSession.Player) -> bool:
	if state != State.PLAYING:
		return false
	match player:
		Player.ONE:
			return one.act(elapsed)
		Player.TWO:
			return two.act(elapsed)
	return false


func pause() -> bool:
	if state != State.COUNTDOWN and state != State.PLAYING:
		return false
	_paused_state = state
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	state = _paused_state
	if state == State.PLAYING:
		one.interrupt_bite(elapsed)
		two.interrupt_bite(elapsed)
	return true


func result() -> GameResult:
	return GameResult.new(one.score, two.score) if state == State.FINISHED else null
