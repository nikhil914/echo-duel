class_name PlayUpdater
extends AppUpdater
## Google Play in-app updates, through the Android plugin in addons/play_update.

const PLUGIN: String = "PlayUpdate"

var _plugin: Object


func _init(plugin: Object) -> void:
	_plugin = plugin
	_plugin.connect("update_state", _on_state)
	_plugin.connect("update_declined", _on_declined)


func check() -> void:
	_plugin.call("check")


func start() -> void:
	_plugin.call("start")


func install() -> void:
	_plugin.call("install")


func _on_state(new_state: int, new_version: int, is_immediate: bool) -> void:
	state = new_state as State
	version = new_version
	immediate = is_immediate
	changed.emit()


func _on_declined(old_version: int, was_immediate: bool) -> void:
	version = old_version
	immediate = was_immediate
	declined.emit()
