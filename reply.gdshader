shader_type spatial;

uniform sampler2D paper : source_color, filter_linear_mipmap, repeat_disable;
uniform float row;

void fragment() {
	vec2 p = UV*vec2(900.,550.);
	// Preserve the derivatives across the two joins in the stationery.
	float src = p.y;
	if (p.y>170.) src = p.y<450. ? p.y+100.+280.*row : p.y-280.;
	vec2 scale = vec2(900.,1950.);
	vec3 stock = textureGrad(paper,vec2(p.x,src)/scale,dFdx(p)/scale,dFdy(p)/scale).rgb;
	vec2 edge = min(UV,1.-UV);
	float tooth = fract(52.982*fract(dot(floor(p*.5),vec2(.06711,.00584))));
	stock *= (.91+.09*tooth)*(.65+.35*smoothstep(0.,.036,min(edge.x,edge.y)));
	float fold = p.x-449.+sin(.014*p.y);
	stock *= .97+.055*sin(.51*fold)*(1.-smoothstep(0.,8.,abs(fold)));
	ALBEDO = stock;
	EMISSION = stock*.29;
	ROUGHNESS = .97;
}
