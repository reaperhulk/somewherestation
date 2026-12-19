shader_type spatial;
render_mode cull_disabled;
uniform sampler2D plants : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 trim[6];
uniform bool cutaway = false;
varying vec2 atlas;
varying float shade;

void vertex() {
	// Crop in bind pose. Wind, shading and atlas sampling still use the
	// original card coordinates so every stem keeps its hinge and sway.
	vec3 bounds = trim[int(INSTANCE_CUSTOM.x+3.*INSTANCE_CUSTOM.y)];
	float width = 1.-2.*bounds.x;
	vec2 uv = vec2(bounds.x+UV.x*width,mix(bounds.y,bounds.z,UV.y));
	VERTEX.xz *= width;
	VERTEX.y = 1.-uv.y;
	atlas = (mix(vec2(0.009),vec2(0.991),uv) + INSTANCE_CUSTOM.xy) / vec2(3.,2.);
	shade = INSTANCE_CUSTOM.z * (1.42 - uv.y*0.70);
	VERTEX.x += 0.027 * VERTEX.y * sin(TIME*1.6+INSTANCE_CUSTOM.w);
	if (cutaway && INSTANCE_CUSTOM.xy == vec2(0.0)) {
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
