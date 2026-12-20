shader_type spatial;
uniform sampler2D page : source_color, filter_linear_mipmap, repeat_disable;

uniform float phrase = -1.;

void fragment() {
	vec2 p = UV2*vec2(900.,1000.);
	vec3 stock = texture(page,UV).rgb;
	float fleck = fract(52.982*fract(dot(floor(p*.42),vec2(.06711,.00584))));
	float fold = abs(p.y-500.+1.4*sin(p.x*.01));
	float edge = min(min(p.x,900.-p.x),min(p.y,1000.-p.y));
	stock *= (.94+.06*fleck)*(.73+.27*smoothstep(0.,60.,edge));
	stock *= .87+.13*smoothstep(0.,4.,fold);
	// Wash the current box in gold and mark each eighth along its foot.
	if (phrase >= 0.) {
		vec2 grid = (p-vec2(204.,333.))/vec2(216.,180.);
		vec2 cell = floor(grid);
		float key = cell.x+3.*cell.y;
		if (all(greaterThanEqual(cell, vec2(0.))) && all(lessThan(cell,vec2(3.))) &&
				(key == floor(phrase) || phrase >= 9.)) {
			vec2 q = fract(grid);
			float beat = fract(phrase)*12.;
			float strength = (1.-smoothstep(.0,.9,fract(beat/3.)))*.18+.64;
			vec2 rim = abs(q-.5);
			stock *= mix(vec3(1.),vec3(1.,.61,.16),strength);
			if (max(rim.x,rim.y)>.465 || (q.y>.89 && q.x<(floor(beat)+1.)/12.)) {
				stock = vec3(.44,.054,.009);
			}
		}
	}
	ALBEDO = stock;
	EMISSION = stock*.29;
	ROUGHNESS = .92;
}
