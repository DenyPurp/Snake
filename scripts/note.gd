extends Node2D

var collected: bool = false


func _ready() -> void:
	var area := get_node_or_null("Area2D") as Area2D
	if area:
		area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if collected or not visible or body == null or not body.is_in_group("player"):
		return
	if not body.has_method("collect_note"):
		return
	collected = true
	body.call_deferred("collect_note")
