shader_type spatial;
render_mode cull_disabled;
uniform sampler2D prints : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 ink = COLOR.rgb;
	if (UV.x>=0.) { ink = texture(prints,UV).rgb; }
	ALBEDO = ink;
	EMISSION = ink*vec3(0.23,0.18,0.13);
	ROUGHNESS = 0.91;
}
