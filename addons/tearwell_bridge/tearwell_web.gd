class_name TearwellWeb
extends RefCounted
## Small GDScript wrapper around the TearwellBridge Android plugin.
## On non-Android platforms the wrapper is not available.

signal page_loaded(url: String)
signal page_error(message: String)
signal back_exit()

var available: bool = false
var _plugin = null


func _init() -> void:
	if not Engine.has_singleton("TearwellBridge"):
		return
	_plugin = Engine.get_singleton("TearwellBridge")
	available = _plugin != null
	if available:
		_plugin.connect("page_loaded", _on_page_loaded)
		_plugin.connect("page_error", _on_page_error)
		_plugin.connect("back_exit", _on_back_exit)


func open(url: String) -> void:
	if available:
		_plugin.open(url)


func reload() -> void:
	if available:
		_plugin.reload()


func eval(js: String) -> void:
	if available:
		_plugin.eval(js)


func set_visible(visible: bool) -> void:
	if available:
		_plugin.setVisible(visible)


func exit_app() -> void:
	if available:
		_plugin.exitApp()


func _on_page_loaded(url: String) -> void:
	page_loaded.emit(url)


func _on_page_error(message: String) -> void:
	page_error.emit(message)


func _on_back_exit() -> void:
	back_exit.emit()
