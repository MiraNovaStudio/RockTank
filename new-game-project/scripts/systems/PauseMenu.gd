extends CanvasLayer

@onready var _resume_button: Button = $Center/MenuPanel/Options/ResumeButton
@onready var _exit_button: Button = $Center/MenuPanel/Options/ExitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume_button.pressed.connect(resume)
	_exit_button.pressed.connect(_exit)


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("ui_cancel"):
		return
	var room := get_parent() as Room
	if room != null and room.finished:
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if get_tree().paused:
		resume()
	else:
		pause()


func pause() -> void:
	get_tree().paused = true
	visible = true
	_resume_button.grab_focus()


func resume() -> void:
	var room := get_parent() as Room
	if room != null and room.finished:
		return
	visible = false
	get_tree().paused = false


func _exit() -> void:
	get_tree().quit()
