shader_type spatial;
render_mode cull_disabled;
uniform float dusk;
uniform bool lit;
uniform vec3 flame;
uniform sampler2D horizon : repeat_enable, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D paper : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
#include "res://painted_sky.gdshaderinc"

varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 p = local_pos;
	vec3 n = abs((vec4(NORMAL,0.)*(VIEW_MATRIX*MODEL_MATRIX)).xyz);
	vec2 uv = n.y>.7 ? p.xz : (n.x>.7 ? p.zy : p.xy);
	if (p.z<.13 || abs(p.x)>.955) uv = uv.yx;
	float wear = texture(grain,uv*vec2(.44,1.74)).r;
	ALBEDO = COLOR.rgb*(.41+.92*wear);
	ROUGHNESS = .78;
	EMISSION = vec3(0.);
	if (UV.x>=0.) {
		ALBEDO = texture(paper,UV).rgb;
	} else if (UV.x< -4.5) {
		ROUGHNESS = .23;
		EMISSION = COLOR.rgb*(.18+.84*dusk);
	} else if (UV.x< -3.5) {
		EMISSION = vec3(1.,.54,.18)*(.83+dusk*2.4);
	} else if (UV.x< -2.5) {
		// A slightly convex, silvered plate catches the painted panorama.
		vec2 along = p.xy-vec2(-.485,1.331);
		vec3 face = normalize(mat3((VIEW_MATRIX*MODEL_MATRIX))*vec3(.36*along,.99));
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,face);
		ray.y += .104;
		float rim = smoothstep(.88,1.,max(abs(along.x)/.291,abs(along.y)/.332));
		EMISSION = painted_sky(normalize(ray))*(.72+.21*wear)*(1.-.6*rim);
		ALBEDO *= .13;
		ROUGHNESS = .19;
	} else if (UV.x< -1.5) {
		METALLIC = .72;
		ROUGHNESS = .27;
	}
	// The light is confined to this one surface, including the newspaper.
	vec3 delta = p-flame;
	float pool = 1./(1.+6.*dot(delta,delta));
	EMISSION += ALBEDO*(.15+(lit ? vec3(1.,.55,.23)*pool*(.38+2.18*dusk) : vec3(0.)));
}
