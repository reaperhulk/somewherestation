shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sketches : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec3 p = local;
	float wear = texture(grain,vec2(p.x+p.z,p.y+p.z)*vec2(1.1,3.3)).r;
	ALBEDO = COLOR.rgb*(.6+.8*wear);
	if (UV.x>=0.) {
		float edge = min(.218-abs(p.x),.163-abs(p.y-.795));
		float stain = smoothstep(.0,.018,edge);
		ALBEDO = texture(sketches,UV).rgb*(.8+.37*wear)*mix(vec3(.7,.53,.39),vec3(1.),stain);
	} else if (p.y>.604 && p.y<.608) {
		ALBEDO *= .62+.38*smoothstep(.026,.107,p.z);
	}
	ROUGHNESS = .78;
	EMISSION = ALBEDO*(UV.x>=0. ? .39 : .14);
}
