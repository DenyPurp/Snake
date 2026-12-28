shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D short_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D braid_atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 braid;
uniform vec2 skew;
uniform vec4 closed;
uniform vec4 bend;
uniform vec2 rotation_cs;
uniform float seconds;
uniform vec2 focus;
uniform vec2 normal;

uniform float junction;
bool water(vec3 c){
	return c.b>c.g && c.g>c.r;
}
void fragment(){
	vec2 world=floor((UV-0.5)*5120.0);
	vec2 p=vec2(dot(world,rotation_cs),dot(world,vec2(-rotation_cs.y,rotation_cs.x)));
	p.y-=skew.y*(1.0-cos(p.x*0.0016))+bend.z*sin(p.x*0.0029)+bend.w*sin(p.x*0.0041);
	p.x-=skew.x*(1.0-cos(p.y*0.0016))+bend.x*sin(p.y*0.0025)+bend.y*sin(p.y*0.0043);
	// Reflect the strip of wilderness beyond the edge of the baked map.
	vec2 src=sign(round(p)+0.5)*(2048.0-abs(abs(round(p)+0.5)-2048.0))-0.5;
	ivec2 px=ivec2(src+2048.0);
	bool west=p.x<0.0;
	bool north=p.y<(west ? -235.0 : -395.0);
	bool alt=(north ? (west ? closed.x : closed.y) : (west ? closed.z : closed.w))>0.0;
	bool cut=!north && (west ? braid.x : braid.y)>0.0;
	vec3 rgb = cut ? texelFetch(braid_atlas,px,0).rgb : alt ? texelFetch(short_atlas,px,0).rgb : texelFetch(atlas,px,0).rgb;
	vec2 d = world-focus;
	float bank = abs(dot(d,normal))*(1.0-0.60*junction);
	if(bank>81.0){
		if(water(rgb) && bank>96.0){
			float wave = sin(float(px.y/3)*1.3+floor(seconds*5.0)*0.4+float(px.x)*0.02);
			ivec2 other = clamp(px+ivec2(int(round(wave*2.0)),0),ivec2(0),ivec2(4095));
			vec3 sample_col = cut ? texelFetch(braid_atlas,other,0).rgb : alt ? texelFetch(short_atlas,other,0).rgb : texelFetch(atlas,other,0).rgb;
			if(water(sample_col) && rgb.r>0.095 && sample_col.r>0.095) rgb=sample_col;
		}



	}
	COLOR=vec4(rgb,1.0);
}
