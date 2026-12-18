shader_type spatial;
uniform float dusk = 0.0;
varying vec2 pane;
varying vec2 extent;
varying float warmth;
varying vec3 world;
varying flat float pane_type;
// The depot glass stays opaque. Trace through it to two parallel planes
// so that the mail slots move behind the lamp when the camera orbits.
vec3 office(vec2 at, vec2 ray, float aa, float evening, float offset) {
	vec2 back = at - ray*0.49;
	vec2 slot = back*vec2(3.2,4.4);
	vec2 cell = fract(slot);
	vec2 edge = min(cell,1.-cell);
	float id = fract(dot(floor(slot),vec2(0.73,0.37)));
	float open_slot = smoothstep(0.025,0.07+aa*5.,min(edge.x,edge.y));
	float letters = step(0.43,id)*smoothstep(0.06,0.11+aa*4.,edge.x)*
		(1.-smoothstep(0.16+id*0.31,0.2+id*0.31+aa*5.,cell.y));
	vec3 wood = vec3(0.17,0.056,0.018);
	vec3 room = mix(wood,vec3(0.025,0.012,0.008)+letters*vec3(0.35,0.19,0.065),open_slot);
	room = mix(room,wood*0.44,smoothstep(0.012,0.036,aa));
	vec2 desk = at-ray*0.16;
	float x = fract(desk.x*0.78+offset)-0.5;
	float d = length(vec2(x*1.32,desk.y-1.22));
	float stem = 1.-smoothstep(0.014,0.018+aa,abs(x));
	float lamp = 1.-smoothstep(0.045,0.051+aa,d);
	float shade = 1.-smoothstep(0.057,0.061+aa,abs(desk.y-1.309)+abs(x)*0.66);
	float foot = 1.-smoothstep(0.044,0.049+aa,abs(desk.y-0.98)+abs(x)*0.74);
	float counter = smoothstep(0.943-aa,0.955+aa,desk.y);
	float brass = max(max(shade,foot),stem*counter);
	room = mix(room*counter,vec3(0.32,0.127,0.032),brass);
	room += wood*0.85*(1.-smoothstep(0.014,0.019+aa,abs(desk.y-0.931)));
	room *= 0.5+0.9*evening;
	room += vec3(1.,0.48,0.13)*(0.42+evening)*(lamp*2.1+0.023/(0.032+d*d*6.));
	return room;
}

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pane_type = INSTANCE_CUSTOM.x;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pane = abs(NORMAL.x)>0.5 ? VERTEX.zy : VERTEX.xy;
	extent = abs(NORMAL.x)>0.5 ? s.zy : s.xy;
	warmth = fract(dot(INSTANCE_CUSTOM.yz,vec2(17.3,3.8)));
}
void fragment() {
	vec2 edge = (0.5-abs(pane))*extent;
	float aa = max(0.001,fwidth(edge.x)+fwidth(edge.y));
	float rim = min(edge.x,edge.y);
	float visible = smoothstep(0.011-aa*0.5,0.016+aa*0.5,rim);
	bool lantern = extent.y < 0.29;
	float crossbar = abs(pane.y-0.09)*extent.y;
	if (extent.y>0.45) {
		visible *= smoothstep(0.008-aa*0.35,0.016+aa*0.35,crossbar);
	}
	float glow = 1.0 - min(1.,length(pane*vec2(1.25,1.75)));
	float sky = clamp((mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y+0.45,0.,1.);
	float lamp = lantern ? 1.55 : 0.22+0.48*warmth;
	float light = visible*lamp*(0.38+1.4*glow);
	ALBEDO = mix(vec3(0.097,0.05,0.022),vec3(0.058,0.042,0.028)+sky*vec3(0.16,0.16,0.2),visible);
	EMISSION = vec3(1.,0.41+glow*0.13,0.094)*light*(lantern ? 1.2+dusk : 0.6+2.2*dusk);
	if (pane_type>1.5) {
		// Etched stars in amber glass. Keep the points legible at the mail desk.
		vec2 q = abs(pane)*vec2(1.,1.18);
		float star = max(q.x,q.y)+2.5*min(q.x,q.y);
		float shine = 1.-smoothstep(0.285,0.31+aa*5.,star);
		EMISSION = visible*(vec3(0.55,0.09,0.016)+vec3(1.8,0.93,0.32)*shine)*(0.57+dusk);
	} else if (pane_type>0.5) {
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec2 pos = abs(n.x)>0.5 ? world.zy : world.xy;
		vec2 ray = (abs(n.x)>0.5 ? eye.zy : eye.xy)/max(0.35,dot(eye,n));
		vec3 interior = office(pos,ray,aa,dusk,abs(n.x)>0.5 ? 0.26 : 0.05);
		float joinery = abs(pane.x)*extent.x;
		if (extent.x>0.5) {
			visible *= smoothstep(0.012-aa*0.4,0.018+aa*0.4,joinery);
		}
		float glint = sky*sky*(0.045+0.21*(1.-dusk));
		ALBEDO = mix(vec3(0.28,0.134,0.036),vec3(0.023,0.034,0.045)+vec3(0.54,0.72,0.96)*glint,visible);
		// Keep the pools of lamplight legible when the shelves fall below a pixel.
		EMISSION = visible*(interior+vec3(1.,0.38,0.07)*dusk*(0.12+0.59*glow));
	}
	ROUGHNESS = 0.28;
}
