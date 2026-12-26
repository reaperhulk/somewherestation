shader_type spatial;
render_mode cull_disabled;
uniform sampler2D poster : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	bool ink = UV.x > 0.0;
	vec3 paint = ink ? texture(poster, UV).rgb : COLOR.rgb;
	float grain = fract(sin(dot(floor(UV * vec2(900.,260.)),vec2(4.37,18.11))) * 1763.3);
	ALBEDO = paint * (ink ? .94 + .09*grain : 1.);
	EMISSION = paint * (ink ? .27 : .055);
	ROUGHNESS = ink ? .55 : .72;
}
