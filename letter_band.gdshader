shader_type spatial;
uniform vec3 seats;
uniform float slide;
uniform vec4 score = vec4(-1.,0.,0.,0.);
#include "res://face_paint.gdshaderinc"
varying flat float finish;
varying flat float lids;
varying vec3 local;
mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	local = VERTEX;
	finish = UV2.y>0.5 ? 2. : (UV2.y< -0.5 ? -1. : UV2.x);
	lids = 0.;
	if (finish>1.5) {
		local.xy = UV2-vec2(0.,1.);
		lids = eyelid(0.21+UV.x*0.32,TIME);
	}
	float pulse = max(score.x,0.);
	float playing = smoothstep(-.15,.12,score.x)*(1.-smoothstep(31.,31.85,pulse));
	float seat = seats[int(UV.x)];
	if (UV.x<.5 && UV.y>2.5) {
		int bit = 1 << int(UV.y-3.);
		float old = (int(score.y)&bit)!=0 ? 1. : 0.;
		float next = (int(score.z)&bit)!=0 ? 1. : 0.;
		VERTEX.y -= .015*mix(old,next,score.w);
	}
	if (UV.y>1.5) {
		if (UV.x<.5 || UV.x>1.5) {
			if (UV.x>1.5) {
				VERTEX.x += slide*smoothstep(.12,.21,VERTEX.z);
			}
			mat2 lift = turn(.53*(1.-playing));
			VERTEX.yz = lift*(VERTEX.yz-vec2(.63,0.))+vec2(.63,0.);
			NORMAL.yz = lift*NORMAL.yz;
		} else if (UV.y>2.5) {
			// Move the thumb across the strings, keeping the elbow planted.
			float weight = smoothstep(-.2,-.08,VERTEX.x);
			VERTEX.y -= weight*.027*playing*sin(pulse*6.2832);
		}
	}
	if (UV.y>.5) {
		mat2 sway = turn(playing*.062*sin(pulse*1.5708+seat*.48));
		mat2 nod = turn(playing*(.031*exp(-fract(pulse)*4.)+.019*sin(pulse*3.14159)));
		VERTEX.xy = sway*(VERTEX.xy-vec2(0.,.41))+vec2(0.,.41);
		NORMAL.xy = sway*NORMAL.xy;
		VERTEX.yz = nod*(VERTEX.yz-vec2(.41,0.))+vec2(.41,0.);
		NORMAL.yz = nod*NORMAL.yz;
	}
	mat2 facing = turn(seat*.21-.11);
	VERTEX.xz = facing*VERTEX.xz;
	NORMAL.xz = facing*NORMAL.xz;
	VERTEX *= .97+.03*UV.x;
	VERTEX.x += seat*.66;
}
#include "res://uniform_paint.gdshaderinc"
