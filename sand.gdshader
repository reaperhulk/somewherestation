shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D grit_tex : filter_linear_mipmap, repeat_enable;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 uv = p.xz + p.y * vec2(0.72, 0.58);
	float silt = texture(grain, uv * 0.041).r;
	vec3 grit = texture(grit_tex, uv * 0.29).rgb;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(grit.g-0.5, 0.0, grit.b-0.5) * 0.67);
	float sand_tone = 0.12 + silt * 0.44 + grit.r * 0.58;
	// Both effects vanish on the plateau. Keep the texture reads above
	// this branch so mip derivatives stay valid across the bank.
	if (p.y < -0.1) {
		float strata = sin(p.y * 31.0 + silt * 5.0);
		float edge = 1.0 - smoothstep(-0.8, -0.1, p.y);
		sand_tone += edge * strata * 0.17;
	}
	ALBEDO = COLOR.rgb * sand_tone;
	// The silt sample can shift the high water mark by at most 0.04.
	if (p.y < -1.08 && p.y >= -1.7) {
		ALBEDO *= 1.0 - 0.44*(1.0-smoothstep(-1.31,-1.12,p.y+0.08*(silt-0.5)));
	}
	ROUGHNESS = 0.96;
}
