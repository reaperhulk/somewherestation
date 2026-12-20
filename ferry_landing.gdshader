shader_type spatial;
uniform sampler2D badge : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform vec4 swing = vec4(1.,0.,1.,0.);
varying vec2 wood;
varying flat float timber;
void vertex() {
	timber = float(COLOR.a>.6 && COLOR.a<.9);
	wood = COLOR.a>.75 ? vec2(VERTEX.x+VERTEX.z,VERTEX.y*.14)
		: (COLOR.a>.68 ? vec2(VERTEX.x,VERTEX.z*.16) : vec2(VERTEX.y+VERTEX.z,VERTEX.x*.16));
	if (COLOR.a>.88 && COLOR.a<.94 && NORMAL.z>.9) {
		timber = 2.;
		wood = vec2(VERTEX.x/.496,(.124-VERTEX.y)/.093)+.5;
	}
	if (COLOR.a>.08 && COLOR.a<.18) {
		VERTEX.yz += vec2(-swing.y,swing.x-1.)*.26;
	} else if (COLOR.a<.6) {
		vec2 turn = COLOR.a>.25 ? swing.xy : swing.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		VERTEX.yz = rotation*VERTEX.yz;
		NORMAL.yz = rotation*NORMAL.yz;
	}
}
#include "res://polished_metal.gdshaderinc"
void fragment() {
	if (timber>1.5) {
		ALBEDO = texture(badge,wood).rgb;
		EMISSION = ALBEDO*.37;
		ROUGHNESS = .38;
	} else if (timber>.5) {
		ALBEDO = COLOR.rgb*(.35+1.03*texture(grain,wood*3.7).r);
		ROUGHNESS = .78;
	} else {
		vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
		polished_metal(COLOR.rgb,r.y,ALBEDO,EMISSION);
		METALLIC = .54;
		ROUGHNESS = .29;
	}
}
