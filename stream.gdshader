shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	vec2 uv = p.xz * vec2(0.09, 0.22);
	float ripple = texture(grain, uv - vec2(0.0, TIME * 0.087)).r;
	float glint = texture(grain, uv * 1.4 + vec2(TIME*0.012,0.0)).r;
	ALBEDO = mix(vec3(0.026,0.12,0.16), vec3(0.15,0.51,0.48), ripple);
	ALBEDO += smoothstep(1.32,1.62,ripple+glint)*0.65;
	ROUGHNESS = 0.32;
}
