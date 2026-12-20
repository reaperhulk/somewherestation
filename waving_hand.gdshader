shader_type spatial;

void vertex() {
	vec3 linen = mix(vec3(0.99,0.86,0.64),vec3(0.59,0.28,0.06),smoothstep(0.75,1.0,UV.y));
	COLOR.rgb = mix(COLOR.rgb,linen,UV.x);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.75;
}
