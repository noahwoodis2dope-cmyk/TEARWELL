extends Control
## Android app shell for Tearwell.
## Shows a dark loading screen while the game page starts, then the
## native Android WebView with the bundled offline game takes over.
## The WebView is created by the TearwellBridge Android plugin.

## Path of the bundled game inside the APK assets folder.
const GAME_ASSET_URL := "file:///android_asset/game/tearwell_game.html"

@onready var loading: Control = $Loading
@onready var status_label: Label = $Loading/Status
@onready var hint_label: Label = $Loading/Hint

var _web = null


func _ready() -> void:
	if OS.get_name() != "Android":
		status_label.text = "Tearwell"
		hint_label.text = "This is the Android app shell.\nRun the Android build on a phone to play."
		return

	_web = TearwellWeb.new()
	if not _web.available:
		status_label.text = "Could not start the game view."
		hint_label.text = "The TearwellBridge plugin is missing from this build."
		return

	_web.page_loaded.connect(_on_page_loaded)
	_web.page_error.connect(_on_page_error)
	_web.back_exit.connect(_on_back_exit)

	status_label.text = "Descending\u2026"
	_web.open(GAME_ASSET_URL)


func _on_page_loaded(_url: String) -> void:
	loading.visible = false


func _on_page_error(message: String) -> void:
	status_label.text = "The game could not load."
	hint_label.text = "Tap the screen to try again.\n" + message


func _on_back_exit() -> void:
	if _web != null:
		_web.exit_app()


func _gui_input(event: InputEvent) -> void:
	# Tap to reload after a load error (only when the loading screen is visible).
	if loading.visible and _web != null and _web.available and event is InputEventScreenTouch:
		if event.pressed:
			_web.reload()
