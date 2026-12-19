shader_type spatial;

uniform sampler2D print : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;
varying flat vec3 layer;

void vertex(){
	local = VERTEX;
	layer = INSTANCE_CUSTOM.xyz;
	if (NORMAL.y<0.9 && layer.x==2.) { layer.x = 1.; }
}

void fragment(){
	vec3 paper = vec3(0.94,0.73,0.42);
	vec3 gilt = vec3(0.98,0.59,0.16);
	bool bound = layer.y>0.;
	vec3 base = bound ? vec3(0.014,0.091,0.23) : paper;
	ROUGHNESS = 0.83;
	if (layer.x==0.) {
		float h = (local.y+0.5)*layer.z;
		float seam = 1.-smoothstep(0.,0.19,abs(fract(h)-0.5));
		ALBEDO = paper*(0.94-0.38*mix(seam,0.2,smoothstep(0.18,0.6,fwidth(h))));
	} else if (layer.x==2.) {
		float ink = texture(print,local.xz+0.5).r;
		float hinge = 1.-smoothstep(0.,0.014,abs(local.x+0.426));
		ALBEDO = mix(base,bound ? gilt : vec3(0.19,0.042,0.014),ink)*(1.-0.63*hinge);
		if (bound) {
			METALLIC = ink*0.35;
			ROUGHNESS -= ink*0.42;
			EMISSION = ink*gilt*0.19;
		}
	} else if (layer.x==3.) {
		float band = 1.-smoothstep(0.006,0.016,abs(abs(local.z)-0.38));
		ALBEDO = mix(base,gilt,band);
	} else if (layer.x==4.) {
		// A ticket stub or an eastbound timetable tucked between the leaves.
		vec2 p = local.xz-vec2(0.,0.066);
		float bars = min(abs(p.y),abs(abs(p.y)-0.143));
		float e = min(max(abs(p.x+0.17)-0.04,abs(p.y)-0.16),max(abs(p.x)-0.2,bars-0.022));
		ALBEDO = mix(layer.y==1. ? paper : vec3(0.36,0.03,0.018),layer.y==1. ? vec3(0.13,0.02,0.01) : gilt,1.-smoothstep(0.,0.01+fwidth(e),e));
	} else { ALBEDO = base; }
}
