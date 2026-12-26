shader_type spatial;
render_mode specular_disabled;

// The plate is the live picnic pose rendered once, without a second camera at runtime.
uniform bool gilt = false;
uniform bool paw = false;
uniform sampler2D plate : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec2 uv = UV * vec2(1.0, .82 / .71);
	vec3 image = texture(plate, uv * vec2(.924, .858) + vec2(.038, .012)).rgb;
	float value = dot(image, vec3(.29, .59, .12));
	vec2 edge = abs(2.0 * uv - 1.0);
	float fade = smoothstep(.72, 1.16, length(edge)) * .12;
	ALBEDO = mix(vec3(.047,.021,.015), vec3(.93,.75,.46), clamp(pow(value,.72) + fade,0.,1.));
	if (uv.y > 1.0) {
		ALBEDO = vec3(.90,.68,.36);
		if (paw && UV.x > .87) {
			vec2 p = (UV - vec2(.943,.938)) * vec2(13.6,8.2);
			p = mat2(vec2(.93,.37),vec2(-.37,.93)) * p;
			float mark = length((p - vec2(0.,.115)) * vec2(.78,1.)) - .175;
			vec2 q = vec2(abs(p.x),p.y);
			mark = min(mark, length(q-vec2(.28,-.055))-.086);
			mark = min(mark, length(q-vec2(.107,-.221))-.096);
			ALBEDO *= .23 + .77 * smoothstep(-.038,.038,mark);
		}
	}
	ROUGHNESS = .87;
	if (gilt && uv.y < 1.0) {
		vec2 inset = (1.0 - edge) * vec2(.68,.355);
		float line = min(inset.x,inset.y);
		float foil = min(abs(line-.008)-.004,abs(line-.019)-.0016);
		vec2 corner = abs(inset-.036);
		foil = min(foil,abs(corner.x+corner.y-.016)-.003);
		float gold = 1.0-smoothstep(-.001,.001,foil);
		ALBEDO = mix(ALBEDO,vec3(.98,.52,.11),gold);
		EMISSION = vec3(.23,.105,.012)*gold;
	}
}
