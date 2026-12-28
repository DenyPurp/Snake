shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_nearest;
uniform float seconds = 0.0;
uniform float middle = 780.;
uniform float spacing = 54.;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

vec3 tile(vec2 at) {
	vec2 pixel = floor(at)+.5+clamp((fract(at)-.5)*1.5,-.5,.5);
	return texture(atlas,pixel/vec2(256.,320.)).rgb;
}

void fragment() {
	vec2 p = world;
	float r = length(p);
	float angle = atan(p.y,p.x)/6.2831853;
	float half_width = spacing*2.5;
	float edge = abs(r-middle)-half_width;
	float along = fract(angle)*4864.;
	vec3 col = vec3(.009,.007,.012);
	if (edge<0.) {
		float lane = floor((r-middle)/spacing+.5);
		float t = (r-middle)-lane*spacing;
		float x = fract(angle)*(4864.+lane*256.);
		vec2 uv = vec2(mod(x,80.),64.+t);
		col = tile(uv)*vec3(.88,.85,.82);
		if (abs(t)>spacing*.5-5.) {
			col *= .42;
			if (abs(t)>spacing*.5-3. && abs(t)<spacing*.5-2.) col=vec3(.42,.32,.18);
			if (abs(t)+abs(mod(x,32.)-16.)<spacing*.5+1. && abs(t)>spacing*.5-2.) col=vec3(.9,.68,.33);
		}
	} else if (edge<12.) {
		col = tile(vec2(mod(along,256.),232.+mod(edge,8.)));
		if (edge<1.) col=vec3(.82,.6,.34);
	} else if (r>middle) {
		float arc = angle*5632.;
		vec2 uv = vec2(mod(arc,256.),mod(91.-edge,80.));
		col = tile(uv+vec2(0.,128.));
		vec2 flame = vec2(mod(arc,32.)-16.,uv.y-55.);
		col+=vec3(.54,.21,.038)*exp(-length(flame)*.113)*(.88+.12*sin(6.*seconds+floor(arc/32.)));
		col *= 1.-smoothstep(66.,145.,edge);
	} else if (edge<44.) {
		float rib=mod(angle*4096.,64.);
		col=tile(vec2(rib,128.+edge))*(1.-smoothstep(12.,44.,edge))*.56;
	}
	if (edge<0.) {
		float glow = exp(-length(vec2(mod(angle*5632.,32.)-16.,r-middle-half_width))*.046);
		col+=vec3(.21,.084,.013)*glow;
	}
	float shade=1.-.56*smoothstep(.57,1.4,length(SCREEN_UV*2.-1.));
	COLOR=vec4(col*shade,1.);
}
