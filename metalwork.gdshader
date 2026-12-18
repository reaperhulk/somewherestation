shader_type spatial;

void fragment() {
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float glint = pow(max(0.,1.-abs(reflection.y-0.38)),9.);
	vec3 sky = vec3(0.63,0.71,0.86)*smoothstep(0.,0.9,reflection.y);
	vec3 metal = COLOR.rgb;
	ALBEDO = metal*(0.83+0.54*glint);
	METALLIC = 0.66;
	ROUGHNESS = 0.31;
	EMISSION = (sky*0.14+glint*0.39)*(metal+vec3(0.16));
}
