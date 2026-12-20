shader_type spatial;
uniform sampler2D enamel : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void vertex(){
	if (UV2.x>1.5) {
		float t = TIME*2.4+UV2.x;
		float a = .063*sin(t)+.038*sin(1.71*t);
		mat2 swing = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.yz = swing*(VERTEX.yz-vec2(.46,0.))+vec2(.46,0.);
		NORMAL.yz = swing*NORMAL.yz;
	}
}
void fragment(){
	vec3 brass = vec3(.93,.49,.116);
	float r = length(UV-.5);
	ALBEDO = UV2.x<.5 ? vec3(.04,.029,.018) : brass;
	ROUGHNESS = .35;
	METALLIC = .43;
	if (UV2.y>.5) {
		vec2 at = vec2((UV.x+UV2.x-2.)/3.,UV.y);
		float bevel = smoothstep(.466,.48,r);
		ALBEDO = mix(texture(enamel,at).rgb,brass*(1.4-.85*smoothstep(.48,.5,r)),bevel);
		METALLIC = .43*bevel;
		ROUGHNESS = .48-.19*bevel;
	}
}
