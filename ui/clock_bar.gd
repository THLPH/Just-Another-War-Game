extends HBoxContainer
## Date and speed buttons.

const BUTTON_FONT_SIZE = 22

@export var clock: GameClock
@export var commands: Commands
@export var time_label: Label

var _buttons: Dictionary[int, Button] = {}

func _ready() -> void:
	for speed in GameClock.get_available_speeds():
		_add_button(speed)
	clock.speed_changed.connect(_update_buttons)
	_update_buttons()

func _process(_delta: float) -> void:
	time_label.text = GameClock.format_time(clock.hours)

func _add_button(speed: int) -> void:
	var button := Button.new()
	button.text = "Pause" if speed == GameClock.PAUSED else "%dx" % speed
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_on_button_pressed.bind(speed))
	add_child(button)
	_buttons[speed] = button

func _on_button_pressed(speed: int) -> void:
	commands.request_speed(speed)
	_update_buttons() # Keep showing the real speed until the host agrees

func _update_buttons() -> void:
	for speed in _buttons:
		_buttons[speed].set_pressed_no_signal(speed == clock.speed)
