shader_type canvas_item;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	centered.x *= 1.15;
	float dist = length(centered);
	float shade = smoothstep(0.42, 1.18, dist);
	COLOR = vec4(0.0, 0.0, 0.0, shade * 0.78);
}
