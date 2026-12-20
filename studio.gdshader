shader_type spatial;
render_mode unshaded, fog_disabled, cull_front;
uniform vec3 backdrop : source_color;
uniform vec3 bounce : source_color;
uniform sampler2D horizon : repeat_enable, filter_linear;
uniform float dusk;
uniform float scenery;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

#include "res://painted_sky.gdshaderinc"

void fragment() {
	vec2 margin = max(abs(world.xz) - vec2(16.3,11.3),vec2(0.0));
	float distance_to_edge = length(margin);
	vec2 center = world.xz-vec2(-12.0,-8.0);
	float pool = exp(-dot(center,center)/650.);
	float contact = 1.0 - 0.78*exp(-1.65*distance_to_edge);
	vec3 table = (backdrop+bounce*pool)*contact;
	float weight = scenery*smoothstep(1.0,14.,distance_to_edge);
	if (weight>0.001) {
		vec3 ray = normalize(world-CAMERA_POSITION_WORLD);
		table = mix(table,painted_sky(ray),weight);
	}
	ALBEDO = table;
}
