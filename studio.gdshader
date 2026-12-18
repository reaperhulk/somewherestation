shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 backdrop : source_color;
uniform vec3 bounce : source_color;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 margin = max(abs(world) - vec2(16.3,11.3),vec2(0.0));
	float distance_to_edge = length(margin);
	float pool = exp(-dot(world-vec2(-12.0,-8.0),world-vec2(-12.0,-8.0))/650.);
	float contact = 1.0 - 0.78*exp(-1.65*distance_to_edge);
	ALBEDO = (backdrop+bounce*pool)*contact;
}
