shader_type spatial;
uniform sampler2D enamel : filter_linear_mipmap, repeat_disable;
varying vec3 skin;
varying vec3 hair;

void vertex() {
	skin = pow(COLOR.rgb,vec3(2.2));
	hair = pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
}

void fragment() {
	vec3 mask = texture(enamel,UV).rgb;
	vec3 ink = UV.y<0.34 || abs(UV.x-0.5)>0.17 ? hair : vec3(0.011,0.006,0.005);
	ALBEDO = mix(skin*mask.r,ink,mask.g)+mask.b*0.72;
	ROUGHNESS = 0.71;
}
