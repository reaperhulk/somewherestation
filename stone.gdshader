shader_type spatial;

// The two stone scatters are static. Their transform already carries
// the offset and scale needed for the same metre projection as the depot.
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec2 metres;
varying vec3 paint;

void vertex() {
	// This five-sided stone has only an equator and two poles. The
	// equator projects at y=0 and the poles project at x=z=0, so only
	// one horizontal scale contributes to the texture at any vertex.
	bool side = abs(NORMAL.x)>0.7;
	vec3 axis = side ? MODEL_MATRIX[2].xyz : MODEL_MATRIX[0].xyz;
	float u = (side ? VERTEX.z : VERTEX.x)*length(axis);
	metres = vec2(u,0.) + MODEL_MATRIX[3].xz;
	paint = COLOR.rgb;
}

void fragment() {
	vec3 tex = texture(rock,metres*0.57).rgb;
	vec2 slope = (tex.gb-0.5)*0.49;
	NORMAL = normalize(normalize(NORMAL) + TANGENT*slope.x + BINORMAL*slope.y);
	ALBEDO = paint * (0.22+tex.r*1.05);
	ROUGHNESS = 0.84;
}
