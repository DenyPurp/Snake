shader_type canvas_item;
// Sample the rotated atlas on a fixed world grid, even at fractional angles.
varying vec2 world;
varying vec4 tint;
void vertex() {
	tint = COLOR;
	world = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}
void fragment() {
	vec2 delta = floor(world)+0.5-world;
	vec2 coord = UV + delta.x*dFdx(UV)/dFdx(world.x) + delta.y*dFdy(UV)/dFdy(world.y);
	COLOR = texture(TEXTURE,coord) * tint;
}
