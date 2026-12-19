shader_type spatial;
render_mode cull_disabled;

// The hand supplies stroke phase and lift. Travel down the flag is
// delayed, so the free edge follows through when the wrist reverses.
instance uniform vec2 stroke;
const int PANELS = 12;
vec3 slope(float x, float y) {
	float travel = stroke.x-2.1*x;
	float sag = mix(-0.65,-0.21,stroke.y)*x;
	float lag = stroke.y*(0.39*cos(travel+0.3)-0.12*sin(2.*travel));
	float ripple = 8.6*x+0.8*y;
	float fold = mix(0.21*sin(ripple),0.59*sin(ripple-1.73*stroke.x),stroke.y);
	return normalize(vec3(1.,sag-lag,fold-0.12));
}

void vertex() {
	// Walk from the pinned edge in equal lengths along each strip.
	// Bending into the breeze shortens the projected width.
	float x = UV.x;
	float y = 0.5-UV.y;
	VERTEX = vec3(0.,y*0.16,0.);
	for (int i=0; i<PANELS; i++) {
		float at = (float(i)+0.5)/float(PANELS);
		if (at>x) { break; }
		VERTEX += slope(at,y)*(0.226/float(PANELS));
	}
	NORMAL = normalize(cross(slope(x,y),vec3(0.,1.,0.)));
}

void fragment() {
	vec2 p = UV*vec2(0.226,0.16);
	float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0003,0.012);
	vec2 margins = min(p,vec2(0.226,0.16)-p);
	float edge = min(margins.x,margins.y);
	float stripe = smoothstep(0.184-aa,0.184+aa,p.x);
	vec3 linen = mix(vec3(0.93,0.81,0.56),vec3(0.028,0.19,0.106),stripe);
	float hem = 1.-smoothstep(0.009-aa,0.009+aa,edge);
	float line = min(abs(edge-0.006),abs(p.x-0.181));
	float along = (margins.x<margins.y && edge<0.01) || abs(p.x-0.181)<0.004 ? p.y : p.x;
	float stitch = (1.-smoothstep(0.0005,0.001+aa,line))*step(0.3,fract(along*132.));
	float fine = 1.-smoothstep(0.001,0.004,aa);
	float weave = sin(p.x*2300.)*sin(p.y*2200.);
	ALBEDO = linen*(1.-hem*0.23+fine*(weave*0.053-stitch*0.44));
	ROUGHNESS = 0.94;
}
