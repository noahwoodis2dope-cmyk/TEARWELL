@tool
extends EditorPlugin
## Adds the prebuilt TearwellBridge Android library (AAR) to Android exports.

var _export_plugin: TearwellExportPlugin = null


func _enter_tree() -> void:
	_export_plugin = TearwellExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class TearwellExportPlugin extends EditorExportPlugin:
	func _supports_platform(platform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform, debug: bool) -> PackedStringArray:
		if debug:
			return PackedStringArray(["tearwell_bridge/bin/debug/TearwellBridge-debug.aar"])
		return PackedStringArray(["tearwell_bridge/bin/release/TearwellBridge-release.aar"])

	func _get_android_dependencies(_platform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([])

	func _get_name() -> String:
		return "TearwellBridge"
