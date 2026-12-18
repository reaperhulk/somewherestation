shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 uv = p.xz + p.y * vec2(0.72, 0.58);
	float silt = texture(grain, uv * 0.041).r;
	float grit = texture(grain, uv * 0.36).r;
	float strata = sin(p.y * 31.0 + silt * 5.0);
	float edge = 1.0 - smoothstep(-0.8, -0.1, p.y);
	ALBEDO = COLOR.rgb * (0.45 + silt * 0.45 + grit * 0.37 + edge * strata * 0.17);
	ROUGHNESS = 0.96;
}
