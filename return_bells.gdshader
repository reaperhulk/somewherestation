shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
#include "res://polished_metal.gdshaderinc"

void fragment() {
	float h = UV.y;
	float aa = max(fwidth(h),.0003);
	float brush = texture(grain,UV*vec2(1.,49.)).r;
	vec3 base = mix(vec3(.54,.235,.052),vec3(.98,.65,.26),brush);
	float fillet = min(abs(h-.154),min(abs(h-.207),abs(h-.26)));
	base = mix(base,vec3(.18,.051,.009),1.-smoothstep(.001,.001+aa,fillet));
	float diamond = abs(fract(UV.x*16.)-.5)+abs(h-.18)*23.;
	float inlay = 1.-smoothstep(.28,.28+aa*23.,diamond);
	base = mix(base,vec3(.012,.11,.096),inlay);
	if (h<.067 || h>.286) base = vec3(.13,.055,.026);
	vec3 reflected = reflect(-VIEW,normalize(NORMAL));
	polished_metal(base,(mat3(INV_VIEW_MATRIX)*reflected).y,ALBEDO,EMISSION);
	float light = max(0.,1.-abs(reflected.x+.58)*4.);
	EMISSION += base*(.1+.43*light*light);
	METALLIC = .56-.3*inlay;
	ROUGHNESS = .19+.17*brush;
}
