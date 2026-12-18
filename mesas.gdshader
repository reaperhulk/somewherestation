shader_type spatial;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex(){
	p = VERTEX;
}
void fragment(){
	vec2 uv = p.xz + p.y*vec2(0.61,0.74);
	vec3 grain = texture(grit,uv*0.35).rgb;
	float seam = p.y + 0.033*p.x + 0.078*texture(grit,p.xz*0.09).r;
	float layer = texture(grit,vec2((p.x+p.z)*0.028,seam*0.23)).r;
	// Vertical rain streaks interrupt the bedding planes.
	float runoff = texture(grit,p.xz*0.17+p.y*vec2(0.014,0.009)).r;
	float dust = smoothstep(0.26,0.93,layer*0.67+runoff*0.33+0.045*sin(seam*12.0));
	vec3 sandstone = mix(vec3(0.28,0.048,0.023),vec3(0.71,0.25,0.114),dust);
	// The arch stones use a pale limestone finish.
	if (COLOR.a<0.5) {
		float soot = smoothstep(2.75,3.38,p.y+0.28*grain.r) * (1.0-smoothstep(3.29,3.77,p.y));
		sandstone = mix(vec3(0.72,0.41,0.21),vec3(0.15,0.096,0.067),soot*0.91);
	}
	float ledge = max(0.0,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
	ALBEDO = mix(sandstone,vec3(0.77,0.375,0.159),ledge*ledge*0.5)*COLOR.r*(0.48+grain.r*0.65+runoff*0.14);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grain.g-0.5,layer-0.5,grain.b-0.5)*0.6);
	ROUGHNESS = 0.96;
}
