shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = abs(NORMAL);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .58;
	if (UV.y>.5) {
		vec2 along = face.y>.5 ? local.xz : vec2(local.y,local.x+local.z);
		float grain = texture(wood,along*vec2(1.1,2.3)).r;
		ALBEDO *= .42+.94*grain;
		ROUGHNESS = .69;
	} else if (UV.x>.5) {
		// Wrap the check continuously from the table top over either edge.
		vec2 p = vec2(local.x,local.z+sign(local.z)*(.589-local.y));
		vec2 threads = p*13.;
		vec2 coverage = clamp(.5-abs(fract(threads)-.5),0.,.5);
		vec2 width = max(vec2(.001),fwidth(threads));
		vec2 dye = mix(smoothstep(.25-width*.5,.25+width*.5,coverage),vec2(.5),smoothstep(.4,1.,width));
		vec3 red = vec3(.54,.036,.013);
		ALBEDO = mix(ALBEDO,red,(dye.x+dye.y)*.5);
		ROUGHNESS = .91;
	}
}
