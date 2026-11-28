extends CanvasLayer

@onready var _label: Label = $Center/MenuPanel/Options/ResultLabel
@onready var _score_label: Label = $Center/MenuPanel/Options/ScoreLabel
@onready var _again_button: Button = $Center/MenuPanel/Options/AgainButton
@onready var _exit_button: Button = $Center/MenuPanel/Options/ExitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_again_button.focus_mode = Control.FOCUS_NONE
	_exit_button.focus_mode = Control.FOCUS_NONE
	_again_button.pressed.connect(_play_again)
	_exit_button.pressed.connect(_exit)


func show_death(score: int) -> void:
	_label.text = "You died"
	_score_label.text = "Score %d" % score
	visible = true
	get_viewport().gui_release_focus()


func _input(event: InputEvent) -> void:
	if not visible or not _is_restart_key(event):
		return
	get_viewport().set_input_as_handled()
	_play_again()


func _is_restart_key(event: InputEvent) -> bool:
	if event.is_echo() or not event.is_pressed() or not event is InputEventKey:
		return false
	var key := event as InputEventKey
	return key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER


func _play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _exit() -> void:
	get_tree().quit()
