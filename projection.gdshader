shader_type spatial;
uniform sampler2D slides : source_color, filter_linear, repeat_disable;
uniform int slide;
uniform float iris = 1.;

void vertex() {
	float ripple = sin(VERTEX.x*27.)+0.35*sin(VERTEX.x*49.);
	float loose = sin(UV.y*3.14159);
	VERTEX.z += 0.016*ripple*loose;
	VERTEX.y -= 0.024*(1.-4.*pow(abs(UV.x-0.5),2.));
	NORMAL = normalize(vec3(-loose*(0.432*cos(VERTEX.x*27.)+0.274*cos(VERTEX.x*49.)),0.,1.));
}

void fragment() {
	vec2 p = UV-0.5;
	float edge = abs(p.y);
	float fold = 0.94+0.06*sin(p.x*47.);
	float thread = 0.96+0.04*sin(UV.y*760.)*sin(UV.x*940.);
	vec2 glass = p*vec2(1.36,1.11)+0.5;
	vec4 ink = texture(slides,(clamp(glass,0.001,0.999)+vec2(float(slide),0.))/vec2(6.,1.));
	float radius = length(glass-0.5);
	float rim = iris*0.87-0.085;
	float light = 1.-smoothstep(rim,rim+0.08,radius);
	ink.a *= light;
	float spill = light*max(0.,1.-radius*1.54);
	ALBEDO = vec3(0.73,0.58,0.39)*thread*fold*(1.-ink.a*0.96);
	EMISSION = (vec3(0.15,0.077,0.024)*spill+ink.rgb*ink.a*1.12)*fold*thread;
	ROUGHNESS = 0.94;
	if (edge>0.473) {
		float roundness = 1.-abs(edge-0.486)*74.;
		ALBEDO = mix(vec3(0.18,0.055,0.019),vec3(0.88,0.49,0.12),step(0.456,abs(p.x)))*(0.45+roundness);
		EMISSION = vec3(0.);
		ROUGHNESS = 0.45;
	} else if (abs(p.x)>0.487 || edge>0.457) {
		ALBEDO *= vec3(0.34,0.18,0.13);
	}
}
