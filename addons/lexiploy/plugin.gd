@tool
extends EditorPlugin

# Registers the Lexiploy autoload when the plugin is enabled and removes it when disabled.

const AUTOLOAD := "Lexiploy"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD, "res://addons/lexiploy/lexiploy.gd")


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD)
