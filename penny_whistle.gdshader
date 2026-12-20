shader_type spatial;

uniform sampler2D typecase : source_color, filter_linear_mipmap, repeat_disable;

uniform float shade = 0.;

void fragment() {
	vec3 stock = texture(typecase,UV,-.24).rgb;
	if (UV2.x<0.) {
		float course = UV2.y*7.;
		float ink = smoothstep(.02,.17,fract(course))*(1.-smoothstep(.8,1.,fract(course)));
		stock = vec3(.76,.59,.39)*(.44+.56*ink)*(.98-.29*UV2.y);
	} else {
		vec2 p = UV2*vec2(900.,1100.);
		if (shade>0.) {
			vec2 q = (p-vec2(455.,558.))*.00019;
			vec2 d = abs(mat2(vec2(.987,.159),vec2(-.159,.987))*q)-vec2(.081,.0495);
			stock *= 1.-.52*shade*(1.-smoothstep(-.001,.003,max(d.x,d.y)));
		}
		if (p.y>646. && p.y<1001.) stock *= .62+.38*stock;
		float tooth = fract(52.982*fract(dot(floor(p*.47),vec2(.06711,.00584))));
		vec2 border = min(UV2,1.-UV2);
		float edge = smoothstep(0.,.065,min(border.x,border.y));
		float crease = p.y-552.+1.7*sin(p.x*.011);
		stock *= (.92+.08*tooth)*(.76+.24*edge);
		stock *= 1.-.18*(1.-smoothstep(0.,6.,abs(crease)));
	}
	ALBEDO = stock;
	EMISSION = stock*.31;
	ROUGHNESS = .93;
}
