shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_nearest;
uniform float seconds;
uniform float middle;
uniform float spacing;
void fragment(){
 vec2 p=floor(UV*4096.);
 vec3 col=texture(atlas,(p+0.5)/4096.).rgb;
 float margin=abs(length(p-2048.)-middle)-spacing*2.5;
 float wave=sin(p.x*.018+p.y*.006+seconds*.4)+cos(p.y*.03+seconds*.5);
 float haze=smoothstep(-5.,120.,margin);
 col=mix(col,vec3(.055,.105,.12),haze*.45);
 col+=vec3(.028,.045,.055)*floor(max(0.,wave)*3.)*.25*haze;
 COLOR=vec4(col,1.);
}
