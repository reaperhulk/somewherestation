shader_type spatial;

instance uniform vec4 bell_pose = vec4(1.,0.,1.,0.);

void vertex() {
	if (COLOR.a<0.75) {
		vec2 turn = COLOR.a>0.25 ? bell_pose.xy : bell_pose.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		vec2 pin = vec2(-0.81,1.839);
		VERTEX.xy = pin + rotation*(VERTEX.xy-pin);
		NORMAL.xy = rotation*NORMAL.xy;
	}
}

#include "res://polished_metal.gdshaderinc"

void fragment() {
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	polished_metal(COLOR.rgb,reflection.y,ALBEDO,EMISSION);
	METALLIC = 0.66;
	ROUGHNESS = 0.31;
}
