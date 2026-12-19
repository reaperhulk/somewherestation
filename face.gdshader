shader_type spatial;
#include "res://face_paint.gdshaderinc"
varying vec3 skin;
varying vec3 hair;
varying flat float blink;

void vertex() {
	skin = pow(COLOR.rgb,vec3(2.2));
	hair = pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	// Use stable paint and batch slots so a moving head keeps its rhythm.
	float seed = fract(dot(COLOR.rgb,vec3(3.73,2.13,7.91))+float(INSTANCE_ID)*0.38197);
	blink = eyelid(seed,TIME);
}

void fragment() {
	ALBEDO = portrait(UV,skin,hair,blink);
	ROUGHNESS = 0.71;
}
