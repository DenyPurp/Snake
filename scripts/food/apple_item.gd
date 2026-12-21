extends Node2D

@export var kind: String = "red"

var collected: bool = false


func _ready() -> void:
	set_meta("kind", kind)
	var area := get_node_or_null("Area2D") as Area2D
	if area:
		area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if collected or body == null or not body.is_in_group("player"):
		return
	if not body.has_method("collect_apple"):
		return
	collected = true
	body.call_deferred("collect_apple", self)
