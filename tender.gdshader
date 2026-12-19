shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local.xy;
	ROUGHNESS = 0.54;
	METALLIC = 0.28;
	if (UV.x>2.5) {
		vec3 grain = texture(grit,(local.xz+local.y*vec2(0.41,-0.57))*1.72).rgb;
		ALBEDO = vec3(0.043,0.048,0.057)*UV.y*(0.29+grain.r*1.17);
		ROUGHNESS = 0.86-0.19*grain.r;
		SPECULAR = 0.23;
		METALLIC = 0.;
	} else if (UV.x<0.5) {
		ALBEDO = vec3(0.19,0.056,0.022)*(0.18+texture(wood,p*vec2(0.32,0.92)).r);
		ROUGHNESS = 0.84;
		METALLIC = 0.;
	} else {
		ALBEDO = vec3(0.018,0.019,0.026);
		if (UV.x<1.5 && UV.y>0.5) {
			vec2 edge = abs(p-vec2(0.,1.075));
			float rim = max(edge.x-0.95,edge.y-0.255);
			float aa = clamp(fwidth(rim)*0.53,0.001,0.05);
			float gold = 1.-smoothstep(0.012-aa,0.012+aa,abs(rim));
			gold += 0.85*(1.-smoothstep(0.004-aa,0.004+aa,abs(rim+0.036)));
			vec2 stud = vec2(fract(p.x*10.+0.5)-0.5,(edge.y-0.304)*10.);
			float rivet = 1.-smoothstep(0.085,0.14+aa*8.,length(stud));
			ALBEDO += vec3(0.095)*rivet*clamp(stud.y*6.+0.5,0.,1.);
			ALBEDO = mix(ALBEDO,vec3(0.79,0.415,0.105),gold);
		}
	}
}
