shader_type spatial;
varying flat float lamp;

void vertex() {
	lamp = INSTANCE_CUSTOM.r;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.61;
	EMISSION = COLOR.rgb * lamp * 2.2;
}
