shader_type spatial;

uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
#include "res://polished_metal.gdshaderinc"

void fragment() {
	float h = UV.y;
	float grain = texture(patina,UV*vec2(1.,3.)).r;
	float brush = texture(patina,UV*vec2(1.,14.)).r;
	vec3 brass = mix(vec3(.48,.19,.041),vec3(.96,.62,.196),grain);
	float edge = min(h-.184,1.115-h);
	float aa = max(.0005,fwidth(h));
	float wire = 1.-smoothstep(.002,.002+aa,min(abs(edge-.014),abs(edge-.092)));
	float cuff = 1.-smoothstep(.026,.026+aa,abs(edge-.053));
	float lozenge = abs(fract(UV.x*8.)-.5)+abs(edge-.053)*16.;
	float enamel = cuff*smoothstep(.19,.19+aa*16.,lozenge);
	vec3 metal = mix(brass,vec3(.98,.63,.21),cuff);
	metal = mix(metal,vec3(.018,.12,.11),enamel);
	metal = mix(metal,vec3(.105,.035,.013),wire);
	if (h<.121 || (h>=1.157 && h<1.24)) metal = vec3(.055,.038,.027);
	else if (h>1.24) metal = vec3(.42,.035,.009);
	else if (edge<0.) metal = mix(vec3(.26,.065,.017),brass,.36);
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	polished_metal(metal*(.89+.22*brush),reflection.y,ALBEDO,EMISSION);
	// A narrow warm reflection of the platform along the barrel.
	float strip = max(0.,1.-abs(reflect(-VIEW,normalize(NORMAL)).x+.57)*3.8);
	EMISSION += metal*(.08+.41*strip*strip);
	METALLIC = .56-.30*enamel;
	ROUGHNESS = .21+.19*brush;
}
