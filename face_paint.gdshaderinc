uniform sampler2D enamel : filter_linear_mipmap, repeat_disable;
// Leave negative for live action. The portrait test samples a blink in seconds.
uniform float blink_phase = -1.;

float eyelid(float seed, float seconds) {
	float period = 3.1+2.05*seed;
	float t = mod(seconds+period*fract(2.31*seed),period);
	if (blink_phase>=0.) { t = blink_phase; }
	return smoothstep(0.,0.074,t)*(1.-smoothstep(0.096,0.228,t));
}

vec3 portrait(vec2 uv, vec3 skin, vec3 hair, float blink) {
	vec3 mask = texture(enamel,uv).rgb;
	vec3 ink = uv.y<0.34 || abs(uv.x-0.5)>0.17 ? hair : vec3(0.011,0.006,0.005);
	// The painted eyes sit 33 pixels either side of the front meridian in
	// the 512 x 256 atlas. Sweep the upper lid across the fixed iris.
	vec2 p = vec2(abs(uv.x-0.5)*512.-33., uv.y*256.-98.);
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
	// Gouache over turned maple. Anchor fine annual rings in the portrait
	// coordinates so they follow the jaw when a character turns or nods.
	float line = uv.x*151.+.94*sin(uv.y*9.+uv.x*15.)+.18*sin(uv.y*17.);
	float grain = sin(line*6.283)+.48*sin(line*13.3+1.6);
	float visible_grain = 1.-smoothstep(.12,.57,fwidth(line));
	vec3 maple = skin*(mask.r+.088*grain*visible_grain);
	// Two dabs of vermilion and a short curved brush stroke for the smile.
	float blush = length((p-vec2(20.,29.))*vec2(.79,1.));
	maple = mix(maple,skin*vec3(1.32,.34,.33),.78*(1.-smoothstep(10.-aa,14.+aa,blush)));
	float lip = abs(p.y-55.+.013*(p.x+33.)*(p.x+33.));
	float smile = (1.-smoothstep(1.4,2.+aa,lip))*(1.-smoothstep(16.,22.,p.x+33.));
	maple = mix(maple,vec3(.155,.021,.009),smile);
	// The dark pupil and one fleck of ivory read across the platform.
	float iris = length(p*vec2(1.,.88));
	float eye = (1.-smoothstep(7.-aa,8.5+aa,iris))*(1.-smoothstep(.02,.65,blink));
	mask.g = max(mask.g,eye);
	mask.b *= 1.-.62*eye;
	mask.b = max(mask.b,eye*(1.-smoothstep(1.,2.+aa,length(p-vec2(-2.,-3.)))));
	return mix(maple,ink,mask.g)+mask.b*.72;
}
