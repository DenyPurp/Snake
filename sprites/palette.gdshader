shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float contrast = 1.0;
uniform vec3 inks[54];
void fragment(){
	vec3 src = textureLod(screen,SCREEN_UV,0.0).rgb;
	src = clamp((src-0.32)*contrast+0.32,vec3(0.),vec3(1.));
	vec3 best = src;
	float error = 4.0;
	for(int i=0;i<54;i++){
		vec3 d = inks[i]-src;
		float e = dot(d,d);
		if(e<error){ best=inks[i]; error=e; }
	}
	COLOR=vec4(best,1.);
}
