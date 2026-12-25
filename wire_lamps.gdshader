shader_type spatial;
void fragment() {
	float glass = COLOR.a;
	ALBEDO = COLOR.rgb;
	METALLIC = 0.58*(1.-glass);
	ROUGHNESS = .37;
	EMISSION = COLOR.rgb*glass*(.41+.77*pow(max(dot(NORMAL,VIEW),0.),3.));
}
