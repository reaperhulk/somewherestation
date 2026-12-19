shader_type spatial;

// The two stone scatters are static. Their transform already carries
// the offset and scale needed for the same metre projection as the depot.
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec2 metres;
varying vec3 paint;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*size;
	vec3 n = abs(NORMAL);
	metres = n.y>0.7 ? p.xz : n.x>0.7 ? p.zy : p.xy;
	metres += MODEL_MATRIX[3].xz;
	paint = pow(COLOR.rgb,vec3(2.2));
}

void fragment() {
	vec3 tex = texture(rock,metres*0.57).rgb;
	vec2 slope = (tex.gb-0.5)*0.49;
	NORMAL = normalize(normalize(NORMAL) + TANGENT*slope.x + BINORMAL*slope.y);
	ALBEDO = paint * (0.22+tex.r*1.05);
	ROUGHNESS = 0.84;
}
