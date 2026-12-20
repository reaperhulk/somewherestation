void fragment(){
	ALBEDO = COLOR.rgb;
	if (finish>1.5) {
		ALBEDO = portrait(local.xy,COLOR.rgb,vec3(.048,.019,.012),lids);
		ROUGHNESS = .71;
	} else if (finish<-.5) {
		// Four loops of gold braid follow the chest as it sways.
		vec2 p = vec2(abs(local.x),local.y);
		float aa = clamp(fwidth(p.y)*.55,.0006,.015);
		float row = clamp(round((p.y-.47)/.052),0.,3.);
		float y = p.y-(.47+row*.052);
		float width = .045+row*.004;
		float d = length(vec2(p.x-width,y));
		float button = 1.-smoothstep(.011-aa,.012+aa,d);
		float cord = max(p.x-width,abs(y+.009-.009*p.x/width));
		float trim = min(abs(p.y-.39),local.z>0. ? min(p.x,cord) : .1);
		float braid = 1.-smoothstep(.002-aa,.004+aa,trim);
		float detail = (1.-smoothstep(.005,.015,aa))*step(.0,local.z);
		button *= detail;
		braid *= 1.-smoothstep(.004,.014,aa);
		ALBEDO *= .78+.22*smoothstep(.375,.51,p.y);
		ALBEDO = mix(ALBEDO,vec3(.8,.356,.055),braid);
		ALBEDO = mix(ALBEDO,vec3(.98,.56,.11)*(.54+.94*smoothstep(-.009,.01,y)),button);
		METALLIC = .38*button;
		ROUGHNESS = .81-.51*button;
	} else if (finish>0.5) {
		vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		ALBEDO *= 0.7+1.7*(1.0-smoothstep(0.0,0.32,abs(reflected.y-0.32)));
		METALLIC = 0.34;
		ROUGHNESS = 0.27;
	} else {
		ROUGHNESS = 0.81;
	}
}
