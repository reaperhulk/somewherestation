shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

// Rising tongues above a steady coal bed. Only the opening behind the
// grate runs this shader, with no transparency or light pass.
void fragment() {
	vec2 p = vec2(UV.x,1.-UV.y);
	float billow = texture(grain,p*vec2(.32,.086)-vec2(.012,.21)*TIME).r;
	float coal = texture(grain,p*vec2(.66,.31)).r;
	float edge = smoothstep(.0,.14,min(p.x,1.-p.x));
	float heat = (.52+.9*(billow-.5)+.56*(coal-.5)-.64*p.y)*edge;
	vec3 ember = mix(vec3(.095,.008,.002),vec3(1.45,.089,.006),smoothstep(-.12,.22,heat));
	ALBEDO = mix(ember,vec3(3.35,1.4,.21),smoothstep(.23,.6,heat));
}
