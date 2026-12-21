shader_type spatial;
render_mode cull_disabled;

void vertex() {
	float phase = TIME * (32.0 + float(INSTANCE_ID) * 3.0) + float(INSTANCE_ID);
	float flap = 0.52 + 0.73 * sin(phase);
	float offset = max(0.0, abs(VERTEX.x) - 0.009);
	VERTEX.y += offset * sin(flap);
	VERTEX.x += sign(VERTEX.x) * offset * (cos(flap) - 1.0);
	NORMAL = vec3(-sign(VERTEX.x) * sin(flap), cos(flap), 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.91;
	EMISSION = COLOR.rgb * 0.26;
}
