shader_type spatial;
render_mode unshaded, fog_disabled;
uniform bool daylight = false;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(140.0, 36.0);
	if (daylight) {
		float altitude = smoothstep(-1.5, 10.0, -p.y);
		ALBEDO = mix(vec3(1.0,0.68,0.4),vec3(0.18,0.45,0.68),altitude);
	} else {
		float horizon = smoothstep(-4.0, 7.0, p.y);
		vec3 sky = mix(vec3(0.012,0.022,0.092), vec3(0.29,0.078,0.063), horizon);
		vec2 cell = p * 2.1;
		vec2 n = floor(cell);
		float star = fract(sin(dot(n,vec2(12.9898,78.233))) * 43758.5453);
		float radius = length(fract(cell)-vec2(0.25+0.5*fract(star*41.0),0.25+0.5*fract(star*83.0)));
		sky += vec3(1.0,0.85,0.6) * step(0.88,star) * (1.0-smoothstep(0.015,0.078,radius));
		float moon = length(p-vec2(-7.0,0.12));
		ALBEDO = sky + vec3(1.0,0.83,0.64) * (1.0-smoothstep(0.68,0.71,moon)+0.16*exp(-moon));
	}
}
