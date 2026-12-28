extends CanvasLayer
# Lospec Waldgeist (Acid Burritos), Midnight Ablaze (Inkpendude), Rust Gold 8 (Trigo Mathmancer).
const SWATCHES = "a6884a 906c30 825337 83473d 66352e 562923 612638 46332c 323230 3e4055 382d35 323b42 1f2d36 141f25 0b1016 245273 4e7499 5e7e8b 798a92 879ea3 e3ddd1 bdbbae af9e94 907c75 a29f7e 969372 78735d 696353 4f493b 212528 595c55 4b4e4f 57562a 675f30 727234 73804b 5f7b53 3b6d62 32534a ff8274 d53c6a 7c183c 460e2b 31051e 1f0510 130208 f6cd26 ac6b26 563226 331c17 bb7f57 725956 393939 202020"
func _ready():
	layer = 120
	var profile = preload("res://scripts/progression.gd").new()
	AudioServer.set_bus_volume_linear(0,profile.cfg.get_value("settings","volume",80)/100.0)
	if profile.cfg.get_value("settings","full",false) and not "--ui-test" in OS.get_cmdline_user_args():
		get_window().mode=Window.MODE_FULLSCREEN
	var rect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://sprites/palette.gdshader")
	var rgb = PackedVector3Array()
	for hex in SWATCHES.split(" "):
		var c = Color(hex)
		rgb.append(Vector3(c.r,c.g,c.b))
	mat.set_shader_parameter("inks",rgb)
	rect.material = mat
	add_child(rect)

	get_tree().scene_changed.connect(_set_contrast.bind(mat))

func _set_contrast(mat: ShaderMaterial):
	var location = get_tree().current_scene
	var index = int(location.get_meta("location_index",1)) if location else 1
	mat.set_shader_parameter("contrast",1.0+0.18*clampi(index-1,0,6))
