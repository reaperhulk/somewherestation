shader_type spatial;
render_mode unshaded;
uniform sampler2D prints : source_color, filter_linear_mipmap, repeat_disable;
varying float plate;
void vertex() {
	plate = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec2 paper = (UV-0.5)*0.984+0.5;
	paper.y = (paper.y+plate)/3.0;
	vec3 source = texture(prints,paper).rgb;
	float light = pow(dot(source,vec3(0.3,0.59,0.11)),0.45);
	vec2 p = UV*2.0-1.0;
	light *= 1.0-0.44*smoothstep(0.45,2.,dot(p,p));
	vec3 ink = mix(vec3(0.115,0.066,0.046),vec3(1.,0.912,0.72),light);
	ALBEDO = pow(ink,vec3(2.2));
}
