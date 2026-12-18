shader_type spatial;
render_mode cull_disabled;
uniform sampler2D plants : source_color, filter_linear_mipmap, repeat_disable;
uniform bool cutaway = false;
varying vec2 atlas;
varying float shade;

void vertex() {
	atlas = (mix(vec2(0.009),vec2(0.991),UV) + INSTANCE_CUSTOM.xy) / vec2(3.,2.);
	shade = INSTANCE_CUSTOM.z * (1.42 - UV.y*0.70);
	VERTEX.x += 0.027 * (1.0-UV.y) * sin(TIME*1.6+INSTANCE_CUSTOM.w);
	if (cutaway && INSTANCE_CUSTOM.xy == vec2(0.0)) {
		VERTEX = vec3(0.);
	}
	// A soft common normal hides the intersection of the foliage cards.
	NORMAL = normalize(vec3(VERTEX.x,1.3,VERTEX.z));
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
