extends Node2D

var hit_armed: bool = true


func _ready() -> void:
	var area := get_node_or_null("Area2D") as Area2D
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not hit_armed or body == null or not body.is_in_group("player"):
		return
	if not body.has_method("hit_spikes"):
		return
	hit_armed = false
	body.call_deferred("hit_spikes")


func _on_body_exited(body: Node) -> void:
	if body and body.is_in_group("player"):
		hit_armed = true
