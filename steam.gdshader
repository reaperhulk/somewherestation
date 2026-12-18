shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
void vertex() {
	// Rotate the plume towards the camera while preserving the particle scale.
	float scale = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(scale,0.,0.,0.),vec4(0.,scale,0.,0.),
		vec4(0.,0.,scale,0.), MODELVIEW_MATRIX[3]);
}
void fragment() {
	vec2 p = UV - vec2(0.5);
	vec2 drift = vec2(0.016,0.041)*TIME;
	vec2 curl = texture(turbulence,UV*0.067+drift).gb-0.5;
	float vapor = texture(turbulence,UV*0.21+curl*0.046-drift).r;
	float density = 1.-smoothstep(0.07,0.46,length(p+curl*0.19));
	ALBEDO = COLOR.rgb*(0.65+vapor*0.6);
	ALPHA = COLOR.a*density*smoothstep(0.36,0.78,vapor);
}
