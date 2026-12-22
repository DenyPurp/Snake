shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_nearest;
uniform int layer = 0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world);
	vec2 uv = mod(p+vec2(0.,64.),vec2(256.,128.));
	vec3 tint = vec3(1.);
	if (layer == 0) {
		uv = vec2(mod(p.x,256.),128.+mod(p.y+14.,80.));
		tint = vec3(0.77,0.70,0.66);
	} else if (layer == 2) {
		uv = vec2(mod(p.x,256.),232.+mod(p.y,8.));
		tint = vec3(1.38,1.18,0.98);
	} else {
		if (abs(mod(p.y+96.,192.)-96.)>64.) {
			uv.x = mod(p.x,80.);
		}
		float pool = sin(p.x*.018+p.y*.012)*cos(p.y*.025);
		tint = vec3(1.06,1.01,0.94)+0.15*pool;
	}
	vec3 stone = texture(atlas,(uv+0.5)/vec2(256.,320.)).rgb;
	if (layer==0) {
		vec2 fire = vec2(mod(p.x,32.)-16.,uv.y-183.);
		stone += vec3(.34,.14,.025)*exp(-length(fire)*.13)*(.86+.14*sin(TIME*5.+floor(p.x/32.)));
	}
	vec2 edge = abs(SCREEN_UV-.5)*2.;
	float shade = 1.-.53*smoothstep(.57,1.39,length(edge));
	COLOR = vec4(stone*tint*shade,1.);
}
