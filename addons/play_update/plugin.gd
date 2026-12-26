@tool
extends EditorPlugin

const PlayUpdateExport: GDScript = preload("export_plugin.gd")

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = PlayUpdateExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
