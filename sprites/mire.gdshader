shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform float seconds;
bool water(vec3 c){
	return c.b>c.g && c.g>c.r;
}
void fragment(){
	ivec2 px = clamp(ivec2(UV*4096.0),ivec2(0),ivec2(4095));
	vec3 rgb = texelFetch(atlas,px,0).rgb;
	float bank = abs(length(vec2(px)-2048.0)-1450.0);
	if(bank>81.0){
		if(water(rgb) && bank>96.0){
			float wave = sin(float(px.y/3)*1.3+floor(seconds*5.0)*0.4+float(px.x)*0.02);
			ivec2 other = clamp(px+ivec2(int(round(wave*2.0)),0),ivec2(0),ivec2(4095));
			vec3 sample_col = texelFetch(atlas,other,0).rgb;
			if(water(sample_col) && rgb.r>0.095 && sample_col.r>0.095) rgb=sample_col;
		}
		rgb = mix(rgb, vec3(0.09,0.13,0.16),0.29);
		if(bank<86.0) rgb*=0.64;
	}
	COLOR=vec4(rgb,1.0);
}
