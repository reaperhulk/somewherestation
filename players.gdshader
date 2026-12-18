shader_type spatial;
uniform float beat = -1.0;
varying float brass;
mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	float seat = UV.x - 1.0;
	float bar = mod(max(beat,0.0),3.0);
	float playing = smoothstep(-0.25,0.13,beat)*(1.0-smoothstep(23.72,25.1,beat));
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
	brass = UV2.x;
}
void fragment(){
	ALBEDO = COLOR.rgb;
	if (brass>0.5) {
		vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		ALBEDO *= 0.7+1.7*(1.0-smoothstep(0.0,0.32,abs(reflected.y-0.32)));
		METALLIC = 0.34;
		ROUGHNESS = 0.27;
	} else {
		ROUGHNESS = 0.81;
	}
}
