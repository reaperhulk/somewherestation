shader_type spatial;

instance uniform vec4 bell_pose = vec4(1.,0.,1.,0.);

instance uniform vec2 valve_pose = vec2(1.,0.);

instance uniform float pump_lift = 0.;

uniform sampler2D rolled : filter_linear_mipmap, repeat_enable;
uniform sampler2D badge : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 casting;
varying flat float enamel;

void vertex() {
	casting = VERTEX;
	// The stationary number face sits between the bell and valve tags.
	enamel = float(COLOR.a>=.75 && COLOR.a<.79);
	if (COLOR.a<0.75) {
		vec2 turn = COLOR.a>0.25 ? bell_pose.xy : bell_pose.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		vec2 pin = vec2(-0.81,1.839);
		VERTEX.xy = pin + rotation*(VERTEX.xy-pin);
		NORMAL.xy = rotation*NORMAL.xy;
	} else if (COLOR.a>=.79 && COLOR.a<.96 && (COLOR.a<.88 || VERTEX.x<.38)) {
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
	if (enamel>.5) {
		vec2 face = vec2(casting.z,1.19-casting.y)/.17+.5;
		vec3 paint = texture(badge,face).rgb;
		float gold = smoothstep(.05,.38,paint.g);
		polished_metal(paint,reflection.y,ALBEDO,EMISSION);
		EMISSION += paint*(.14+.36*gold);
		METALLIC = .14+.42*gold;
		ROUGHNESS = .39-.12*gold;
	} else {
		// Oblique projection in the rest pose keeps the brushing attached
		// to the bell, whistle lever and pump as they move.
		vec2 uv = casting.xy + casting.z*vec2(.71,-.61);
		vec4 grain = texture(rolled,uv*1.8);
		float gilded = smoothstep(.04,.45,COLOR.r-COLOR.b);
		float fine = 1.-smoothstep(.012,.045,length(fwidth(uv)));
		float tarnish = smoothstep(.41,.94,grain.a)*fine;
		vec3 metal = COLOR.rgb*(.69+.61*grain.r);
		metal *= 1.-tarnish*vec3(.32,.40,.48);
		polished_metal(metal,reflection.y,ALBEDO,EMISSION);
		float ground = smoothstep(.09,.54,-reflection.y);
		EMISSION += (metal+.06)*vec3(.21,.103,.042)*ground;
		METALLIC = .66-.21*tarnish;
		ROUGHNESS = clamp(.43-.13*gilded+.23*tarnish+.32*(.5-grain.r),.19,.61);
	}
}
