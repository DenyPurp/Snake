shader_type canvas_item;
uniform float seconds;

bool water(vec3 ink) {
	return ink.b > ink.g && ink.g > ink.r && ink.r < 0.33;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (water(texel.rgb)) {
		vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
		float phase = floor(seconds * 6.0) * 0.34;
		float dx = sin(floor(pixel.y / 3.0) + phase + pixel.x * 0.03);
		vec4 other = texture(TEXTURE, UV + vec2(round(dx * 2.0) * TEXTURE_PIXEL_SIZE.x, 0.0));
		if (water(other.rgb)) texel = other;
	}
	vec2 edge = abs(SCREEN_UV - 0.5);
	float shade = 1.0 - 0.32 * smoothstep(0.35, 0.68, length(edge));
	COLOR = vec4(texel.rgb * shade, 1.0);
}
