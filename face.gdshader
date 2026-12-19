shader_type spatial;
uniform sampler2D enamel : filter_linear_mipmap, repeat_disable;
// Leave negative for live action. The portrait test samples a blink in seconds.
uniform float blink_phase = -1.;
varying vec3 skin;
varying vec3 hair;
varying flat float blink;

void vertex() {
	skin = pow(COLOR.rgb,vec3(2.2));
	hair = pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	// Use stable paint and batch slots so a moving head keeps its rhythm.
	float seed = fract(dot(COLOR.rgb,vec3(3.73,2.13,7.91))+float(INSTANCE_ID)*0.38197);
	float period = 3.1+2.05*seed;
	float t = mod(TIME+period*fract(2.31*seed),period);
	if (blink_phase>=0.) { t = blink_phase; }
	blink = smoothstep(0.,0.074,t)*(1.-smoothstep(0.096,0.228,t));
}

void fragment() {
	vec3 mask = texture(enamel,UV).rgb;
	vec3 ink = UV.y<0.34 || abs(UV.x-0.5)>0.17 ? hair : vec3(0.011,0.006,0.005);
	// The painted eyes sit 33 pixels either side of the front meridian in
	// the 512 x 256 atlas. Sweep the upper lid across the fixed iris.
	vec2 p = vec2(abs(UV.x-0.5)*512.-33., UV.y*256.-98.);
	float aa = clamp(fwidth(p.y),0.65,3.);
	if (blink>0. && abs(p.x)<23. && abs(p.y)<14.) {
		float arc = clamp(1.-p.x*p.x/256.,0.,1.);
		float lash = mix(-3.-7.*arc,1.+4.5*arc,blink);
		float extent = 1.-smoothstep(14.,21.,abs(p.x));
		float cover = extent*smoothstep(-12.,-8.,p.y)*(1.-smoothstep(lash-aa,lash+aa,p.y));
		cover *= smoothstep(0.,0.24,blink);
		// Conceal the lower outline too as the lids meet.
		cover = max(cover,extent*smoothstep(0.73,1.,blink)*(1.-smoothstep(8.,12.,abs(p.y))));
		float line = (1.-smoothstep(0.,1.45+aa,abs(p.y-lash)))*extent*smoothstep(0.,0.35,blink);
		mask = mix(mask,vec3(0.83-0.12*arc,0.,0.),cover);
		mask.g = max(mask.g,line*0.92);
		mask.b *= 1.-line;
	}
	ALBEDO = mix(skin*mask.r,ink,mask.g)+mask.b*0.72;
	ROUGHNESS = 0.71;
}
