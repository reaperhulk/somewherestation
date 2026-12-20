shader_type spatial;

instance uniform vec4 bell_pose = vec4(1.,0.,1.,0.);

instance uniform vec2 valve_pose = vec2(1.,0.);

instance uniform float pump_lift = 0.;

void vertex() {
	if (COLOR.a<0.75) {
		vec2 turn = COLOR.a>0.25 ? bell_pose.xy : bell_pose.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		vec2 pin = vec2(-0.81,1.839);
		VERTEX.xy = pin + rotation*(VERTEX.xy-pin);
		NORMAL.xy = rotation*NORMAL.xy;
	} else if (COLOR.a<.96 && (COLOR.a<.88 || VERTEX.x<.38)) {
		// Turn the lever and the near end of the cord. The cab end stays put.
		mat2 turn = mat2(valve_pose,vec2(-valve_pose.y,valve_pose.x));
		vec2 pivot = vec2(.145,2.102);
		VERTEX.xy = pivot + turn*(VERTEX.xy-pivot);
		NORMAL.xy = turn*NORMAL.xy;
	} else if (COLOR.a>.96 && COLOR.a<.99) {
		VERTEX.y += pump_lift;
	}
}

#include "res://polished_metal.gdshaderinc"

void fragment() {
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	polished_metal(COLOR.rgb,reflection.y,ALBEDO,EMISSION);
	METALLIC = 0.66;
	ROUGHNESS = 0.31;
}
