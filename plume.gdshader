shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform float dusk;
varying flat vec4 cloud;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	bool whistle = INSTANCE_CUSTOM.y > 2.5;
	bool jet = INSTANCE_CUSTOM.y > 1.5;
	bool beat = INSTANCE_CUSTOM.y > 0.5;
	float seed = INSTANCE_CUSTOM.z;
	float t = age / (whistle ? 0.48 : (jet ? 0.58 : 1.25));
	cloud = vec4(t, seed, jet ? 1.0 : 0.0, beat ? 1.0 : 0.0);
	if (t >= 1.0 || t < 0.0) {
		POSITION = vec4(2.,2.,2.,1.);
	} else {
		float spread = t*(2.0-t);
		float swirl = seed*6.283 + t*2.2;
		vec3 center = MODEL_MATRIX[3].xyz;
		float width;
		if (whistle) {
			// A narrow jet expands around the brass lip and drifts aft.
			center += MODEL_MATRIX[2].xyz*INSTANCE_CUSTOM.w*.13*(1.-exp(-age/.13));
			center.y += .045 + spread*.73;
			center.xz += vec2(.24,-.06)*t*t + vec2(cos(swirl),sin(swirl))*t*.12;
			width = .15 + spread*(.43+.15*seed);
		} else if (jet) {
			center += MODEL_MATRIX[2].xyz*spread*0.83;
			center.y += t*(0.58*t-0.24);
			width = 0.22+spread*0.87;
		} else {
			// Exhaust leaves the moving stack with the train's horizontal
			// velocity. Air resistance bleeds it off in the first few tenths.
			center += MODEL_MATRIX[2].xyz*INSTANCE_CUSTOM.w*0.105*(1.0-exp(-age/0.105));
			center.y += t*(beat ? 2.48 : 1.79)*(1.0+0.21*seed-0.27*t);
			center.xz += vec2(0.9,-0.26)*t*t+vec2(cos(swirl),sin(swirl))*t*0.32;
			width = (beat ? 0.42+1.46*spread : 0.29+1.08*spread)*(0.88+seed*0.26);
		}
		vec4 view = VIEW_MATRIX*vec4(center,1.);
		view.xy += VERTEX.xy*width;
		POSITION = PROJECTION_MATRIX*view;
	}
}

void fragment() {
	float t = cloud.x;
	vec2 offset = vec2(cloud.y,cloud.y*3.1);
	vec2 curl = texture(noise_map,offset+UV*0.043+vec2(0.01,0.039)*t).gb-0.5;
	float detail = texture(noise_map,offset+UV*0.125+curl*0.047-vec2(0.,0.065)*t).r;
	float edge = length(UV-0.5+curl*0.17);
	float density = 1.0-smoothstep(0.02,0.46,edge);
	float light = clamp(0.36+detail*0.75-0.31*UV.y,0.,1.);
	vec3 soot = mix(vec3(0.36,0.31,0.29),vec3(0.94,0.87,0.76),t);
	vec3 tint = mix(soot,vec3(0.93,0.91,0.88),cloud.z);
	ALBEDO = tint*light*mix(vec3(1.),vec3(0.54,0.43,0.48),dusk);
	ALPHA = density*(0.23+smoothstep(0.32,0.73,detail)*0.77)
		*(0.51+0.44*cloud.w)*(1.0-smoothstep(0.05,1.,t));
}
