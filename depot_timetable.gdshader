shader_type spatial;
uniform sampler2D page : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec2 p = UV2*vec2(900.,1000.);
	vec3 stock = texture(page,UV).rgb;
	float fleck = fract(52.982*fract(dot(floor(p*.42),vec2(.06711,.00584))));
	float fold = abs(p.y-500.+1.4*sin(p.x*.01));
	float edge = min(min(p.x,900.-p.x),min(p.y,1000.-p.y));
	stock *= (.94+.06*fleck)*(.73+.27*smoothstep(0.,60.,edge));
	stock *= .87+.13*smoothstep(0.,4.,fold);
	ALBEDO = stock;
	EMISSION = stock*.29;
	ROUGHNESS = .92;
}
