shader_type spatial;
render_mode cull_disabled;
uniform sampler2D plants : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 corners[24];
uniform bool cutaway = false;
varying vec2 atlas;
varying float shade;

void vertex() {
	// Indexed card vertices 0–3 and 4–7 share the same atlas rectangle.
	int tile = int(INSTANCE_CUSTOM.x+3.*INSTANCE_CUSTOM.y);
	vec4 corner = corners[4*tile+(VERTEX_ID & 3)];
	atlas = corner.xy;
	VERTEX.xz *= corner.z;
	VERTEX.y = corner.w;
	shade = INSTANCE_CUSTOM.z * (0.72 + corner.w*0.70);
	VERTEX.x += 0.027 * VERTEX.y * sin(TIME*1.6+INSTANCE_CUSTOM.w);
	if (cutaway && tile == 0) {
		VERTEX = vec3(0.);
	}
}
void fragment() {
	vec4 leaf = texture(plants,atlas);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.32;
	NORMAL = mat3(VIEW_MATRIX) * vec3(0.,1.,0.);
	ALBEDO = leaf.rgb * shade * 1.04;
	ROUGHNESS = 0.93;
	BACKLIGHT = ALBEDO*0.22;
}
