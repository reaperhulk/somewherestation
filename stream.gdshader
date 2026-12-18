shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat float surface;
void vertex() {
	p = VERTEX;
	surface = NORMAL.y;
}
void fragment() {
	// Both currents travel downstream, at different speeds. Let the
	// shallow edges catch light and break up the reflection of the sky.
	float across = p.x + 9.8 + 1.45*sin(p.z*0.52) - 0.6*cos(p.z*0.85);
	float shore = smoothstep(0.32,1.04,abs(across));
	vec2 uv = vec2(across,p.z)*vec2(0.14,0.073);
	float ripple = texture(grain,uv-vec2(0.0,TIME*0.056)).r;
	float chop = texture(grain,uv*vec2(1.37,3.6)+vec2(0.02*ripple,-TIME*0.123)).r;
	vec2 slope = vec2(ripple-0.5,chop-0.5);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)*surface*0.51);
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float foam = smoothstep(1.32,1.61,ripple+chop+0.16*shore);
	vec3 bed = mix(vec3(0.012,0.087,0.096),vec3(0.17,0.23,0.123),shore);
	vec3 sky = vec3(0.55,0.68,0.79);
	ALBEDO = mix(bed*(0.74+0.84*ripple),sky,0.056+0.54*rim*surface);
	ALBEDO += (foam*0.64+0.052*chop)*surface;
	ROUGHNESS = 0.25+0.19*shore;
}
