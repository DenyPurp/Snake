extends Node

const SAVE_PATH := "user://ouroboros_memory.cfg"

var note_collected: bool = false


func _ready() -> void:
	load_memory()


func load_memory() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		note_collected = false
		return
	note_collected = bool(cfg.get_value("memory", "note_collected", false))


func collect_note() -> void:
	note_collected = true
	save_memory()


func save_memory() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("memory", "note_collected", note_collected)
	cfg.save(SAVE_PATH)


func clear_memory_for_tests() -> void:
	note_collected = false
	save_memory()
