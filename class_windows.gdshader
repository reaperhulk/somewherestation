shader_type spatial;
render_mode specular_schlick_ggx;
instance uniform vec3 coat;
instance uniform vec3 book;
varying vec3 wood;

void vertex() {
	wood = VERTEX;
	if (UV.y>.5) COLOR.rgb = UV.y>1.5 ? book : coat;
	// Rotate the entire forearm around its sleeve pin on either side.
	if (UV.x != 0.) {
		float angle = .22*sin(TIME*4.8)-.09;
		float c = cos(angle);
		float s = sin(angle)*sign(UV.x);
		mat2 turn = mat2(vec2(c,s),vec2(-s,c));
		vec2 pin = vec2(abs(UV.x),1.366);
		VERTEX.xy = pin + turn*(VERTEX.xy-pin);
		NORMAL.xy = turn*NORMAL.xy;
	}
}

void fragment() {
	float grain = wood.y*1230.+sin(wood.x*132.+wood.z*62.)*1.9;
	float detail = 1.-smoothstep(.7,3.,fwidth(grain));
	vec3 paint = COLOR.rgb*(1.+detail*(.045*sin(grain)+.023*sin(2.7*grain)));
	ALBEDO = paint;
	ROUGHNESS = .43;
	EMISSION = paint*.23;
}
