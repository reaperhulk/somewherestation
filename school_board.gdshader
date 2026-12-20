shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheets : source_color, filter_linear_mipmap, repeat_disable;
uniform float leaf;

void fragment() {
	ALBEDO = COLOR.rgb;
	if (UV.x>0.) {
		ALBEDO = texture(sheets,vec2(UV.x,(UV.y+leaf)/3.)).rgb;
		EMISSION = ALBEDO*.16;
	}
	ROUGHNESS = .87;
}
