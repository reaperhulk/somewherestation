shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	// Match valley.river in local stream coordinates. Tint the shallows.
	float across = p.x + 1.45*sin(p.z*0.52) - 0.6*cos(p.z*0.85);
	float bank = smoothstep(0.3,1.12,abs(across));
	vec2 uv = vec2(across,p.z)*vec2(0.16,0.085);
	float ripple = texture(grain, uv - vec2(0.0,TIME*0.046)).r;
	float glint = texture(grain, uv*vec2(1.3,2.7) - vec2(0.0,TIME*0.062)).r;
	vec3 deep = vec3(0.016,0.085,0.106);
	vec3 shallows = vec3(0.16,0.24,0.14);
	ALBEDO = mix(deep,shallows,bank) + vec3(0.06,0.27,0.24)*ripple;
	ALBEDO += smoothstep(1.31,1.58,ripple+glint)*0.56;
	ROUGHNESS = 0.32;
}
