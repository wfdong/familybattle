class_name DuelScreen
extends SafeScreen
## Foreground and result handling for the local game scenes.

var _application_suspended := false
var _application_focused := true


func _ready() -> void:
	super._ready()
	tree_exiting.connect(AudioManager.stop)
	# A scene loaded during a transition can miss an earlier OS notification.
	_application_suspended = AppState.application_suspended
	_application_focused = AppState.application_focused


func can_interact() -> bool:
	return not _application_suspended and _application_focused


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_application_suspended = true
		NOTIFICATION_APPLICATION_RESUMED:
			_application_suspended = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_application_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_application_focused = true
		_:
			return
	if is_node_ready():
		if not can_interact():
			_pause_match()
		_update_controls()


func _pause_match() -> void:
	pass


func _update_controls() -> void:
	pass


func show_match_result(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result, session)
