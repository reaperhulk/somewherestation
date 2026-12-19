void polished_metal(vec3 metal, float up, out vec3 albedo, out vec3 emission) {
	float glint = pow(max(0.,1.-abs(up-0.38)),9.);
	vec3 sky = vec3(0.63,0.71,0.86)*smoothstep(0.,0.9,up);
	albedo = metal*(0.83+0.54*glint);
	emission = (sky*0.14+glint*0.39)*(metal+vec3(0.16));
}
