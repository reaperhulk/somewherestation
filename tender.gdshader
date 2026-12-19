shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D lining : filter_linear_mipmap, repeat_disable;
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
			// Read from the front of each side, with the same orientation
			// on both banks. One filtered mask includes the rivets and rules.
			vec2 st = vec2(p.x*sign(local.z)*0.5,(1.06-p.y)/0.75)+0.5;
			float gold = texture(lining,st).r;
			ALBEDO = mix(ALBEDO,vec3(0.86,0.48,0.13),gold);
		}
	}
}
