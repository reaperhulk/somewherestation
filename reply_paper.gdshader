shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 card;

void vertex() {
	card = VERTEX * 1000.0;
}

void fragment() {
	vec2 p = card.xy;
	float fine = texture(grain, p * vec2(.013, .032)).r;
	float coarse = texture(grain, p * .003).r;
	float pulp = .76 + .31 * fine + .18 * coarse;
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	float radius = length(p + vec2(0.,4.));
	if (card.z < 1.9) {
		// Foxed edges and a fine crease under the folded flap.
		float edge = min(125. - abs(p.x),77. - abs(p.y));
		float fold = 0.688 * abs(p.x) - 9. - p.y;
		float shade = 1. - .25 * exp(-abs(fold) * .28) - .2 * exp(-max(radius-25.,0.) * .23);
		tint *= mix(vec3(.63,.41,.24),vec3(1.),smoothstep(-3.,10.,edge + coarse*4.)) * shade;
		ROUGHNESS = .88;
	} else {
		float bevel = .86 + .14 * cos(radius * 1.2 + fine);
		tint *= bevel;
		ROUGHNESS = .42;
	}
	ALBEDO = tint * pulp;
}
