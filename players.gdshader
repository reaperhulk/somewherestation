shader_type spatial;
uniform bool solo = false;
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
	float beat = score.x;
	float seat = UV.x - 1.0;
	if (UV.y>2.5) {
		// The stem top, valve cap and fingertip share one stroke.
		int bit = 1 << int(UV.x*3.+UV.y-3.);
		float prior = (int(score.y)&bit)!=0 ? 1. : 0.;
		float next = (int(score.z)&bit)!=0 ? 1. : 0.;
		VERTEX.y -= .015*mix(prior,next,score.w);
	}
	float bar = mod(max(beat,0.0),3.0);
	float playing = smoothstep(-0.25,0.13,beat)*(1.0-smoothstep(23.72,25.1,beat));
	if (solo && abs(seat)>.5) { playing *= smoothstep(5.35,6.,beat); }
	if (UV.y>1.5) {
		mat2 lift = turn(mix(0.52,0.0,playing));
		VERTEX.yz = lift*(VERTEX.yz-vec2(0.63,0.0))+vec2(0.63,0.0);
		NORMAL.yz = lift*NORMAL.yz;
	}
	if (UV.y>0.5 && playing>0.0) {
		// Bass lands on one, harmony answers on two and three.
		float accent = UV.x>1.5 ? exp(-bar*4.0) : exp(-fract(beat)*4.0);
		if (UV.x<0.5 && bar<1.0 && beat<21.0) { accent = 0.0; }
		mat2 sway = turn(playing*0.083*sin(beat*2.0944+seat*0.53));
		mat2 nod = turn(playing*(0.045*accent+0.022*sin(beat*3.14)));
		VERTEX.xy = sway*(VERTEX.xy-vec2(0.0,0.41))+vec2(0.0,0.41);
		NORMAL.xy = sway*NORMAL.xy;
		VERTEX.yz = nod*(VERTEX.yz-vec2(0.41,0.0))+vec2(0.41,0.0);
		NORMAL.yz = nod*NORMAL.yz;
	}
	mat2 facing = turn(seat*0.16);
	VERTEX.xz = facing*VERTEX.xz;
	NORMAL.xz = facing*NORMAL.xz;
	VERTEX *= 1.04-0.074*abs(seat);
	VERTEX.x += seat*0.61;
}
void fragment(){
	ALBEDO = COLOR.rgb;
	if (finish>1.5) {
		ALBEDO = portrait(local.xy,COLOR.rgb,vec3(.048,.019,.012),lids);
		ROUGHNESS = .71;
	} else if (finish<-.5) {
		// Four loops of gold braid follow the chest as it sways.
		vec2 p = vec2(abs(local.x),local.y);
		float aa = clamp(fwidth(p.y)*.55,.0006,.015);
		float row = clamp(round((p.y-.47)/.052),0.,3.);
		float y = p.y-(.47+row*.052);
		float width = .045+row*.004;
		float d = length(vec2(p.x-width,y));
		float button = 1.-smoothstep(.011-aa,.012+aa,d);
		float cord = max(p.x-width,abs(y+.009-.009*p.x/width));
		float trim = min(abs(p.y-.39),local.z>0. ? min(p.x,cord) : .1);
		float braid = 1.-smoothstep(.002-aa,.004+aa,trim);
		float detail = (1.-smoothstep(.005,.015,aa))*step(.0,local.z);
		button *= detail;
		braid *= 1.-smoothstep(.004,.014,aa);
		ALBEDO *= .78+.22*smoothstep(.375,.51,p.y);
		ALBEDO = mix(ALBEDO,vec3(.8,.356,.055),braid);
		ALBEDO = mix(ALBEDO,vec3(.98,.56,.11)*(.54+.94*smoothstep(-.009,.01,y)),button);
		METALLIC = .38*button;
		ROUGHNESS = .81-.51*button;
	} else if (finish>0.5) {
		vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		ALBEDO *= 0.7+1.7*(1.0-smoothstep(0.0,0.32,abs(reflected.y-0.32)));
		METALLIC = 0.34;
		ROUGHNESS = 0.27;
	} else {
		ROUGHNESS = 0.81;
	}
}
