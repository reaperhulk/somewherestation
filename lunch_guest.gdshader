shader_type spatial;
#include "res://face_paint.gdshaderinc"
uniform vec3 shoulder;
uniform vec3 elbow;
uniform vec3 neck;
instance uniform vec3 hello = vec3(0.);
varying flat float blink;
varying flat float painted;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	painted = UV2.x;
	blink = 0.;
	if (UV2.x>3.5) {
		mat2 raise = turn(.68*hello.x);
		VERTEX.xy = shoulder.xy+raise*(VERTEX.xy-shoulder.xy);
		NORMAL.xy = raise*NORMAL.xy;
	} else if (UV2.x>1.5) {
		vec3 p = VERTEX-neck;
		mat2 nod = turn(.17-.33*hello.z+.018*sin(2.*TIME));
		mat2 look = turn(.13*hello.z+.046*sin(TIME));
		p.yz = nod*p.yz;
		p.xz = look*p.xz;
		NORMAL.yz = nod*NORMAL.yz;
		NORMAL.xz = look*NORMAL.xz;
		VERTEX = p+neck;
		if (UV2.x>2.5) blink = eyelid(.61,TIME);
	} else if (UV2.x>.5) {
		vec3 p = VERTEX-elbow;
		mat2 lift = turn(-hello.x);
		mat2 wave = turn(-hello.y);
		p.yz = lift*p.yz;
		p.xy = wave*p.xy;
		NORMAL.yz = lift*NORMAL.yz;
		NORMAL.xy = wave*NORMAL.xy;
		VERTEX = p+elbow;
		VERTEX.xy += shoulder.xy+turn(.68*hello.x)*(elbow.xy-shoulder.xy)-elbow.xy;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (painted>2.5 && painted<3.5) ALBEDO = portrait(UV,COLOR.rgb,vec3(.055,.017,.013),blink);
	ROUGHNESS = .72;
}
