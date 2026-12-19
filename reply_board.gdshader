shader_type spatial;
varying vec3 wax;

void vertex() {
	wax = COLOR.rgb;
}

void fragment() {
	// A folded flap, lower seams, brass tack and embossed wax rim.
	vec2 p = (UV-0.5)*vec2(1.,0.76);
	float aa = max(fwidth(p.x),fwidth(p.y));
	float flap = p.y+0.82*abs(p.x)-0.055;
	float folds = min(abs(flap),abs(p.y-0.71*abs(p.x))*step(0.,flap)+step(flap,0.));
	float seam = 1.-smoothstep(0.,0.012+aa,folds);
	float edge = min(0.5-abs(p.x),0.38-abs(p.y));
	vec3 paper = mix(vec3(0.57,0.34,0.15),vec3(0.97,0.8,0.49),smoothstep(0.,0.026+aa,edge));
	paper *= (1.-0.46*seam)*(1.-0.16*smoothstep(-aa,aa,flap));
	vec2 seal = p-vec2(0.,0.05);
	float r = length(seal);
	float relief = 1.+0.73*(1.-smoothstep(0.,0.014+aa,abs(r-0.073)))-seal.y*3.;
	float stamp = 1.-smoothstep(0.104-aa,0.104+aa,r);
	vec2 pin = p+vec2(0.,0.30);
	float tack = 1.-smoothstep(0.031-aa,0.031+aa,length(pin));
	ALBEDO = mix(mix(paper,wax*relief,stamp),vec3(0.88,0.48,0.13)*(1.-pin.y*22.),tack);
	ROUGHNESS = 0.87-0.49*stamp-0.56*tack;
	METALLIC = tack;
}
