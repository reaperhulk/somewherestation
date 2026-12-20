shader_type spatial;
uniform float dusk = 0.0;
uniform sampler2D horizon : repeat_enable, filter_linear;
#include "res://painted_sky.gdshaderinc"
uniform float first_light = 4.0;
uniform vec3 designs = vec3(0.);
uniform sampler2D glasswork : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lanterns : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sorting_room : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mercantile : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cider_window : source_color, filter_linear_mipmap, repeat_disable;
uniform int bottles = 0;
uniform vec3 charts;
uniform int postmarks = 0;
uniform int round_letters = 0;
uniform vec2 nocturne = vec2(0.);
varying vec2 pane;
varying vec2 extent;
varying float warmth;
varying vec3 world;
varying flat float pane_type;
// The depot glass stays opaque. Trace through it to two parallel planes
// so that the mail slots move behind the lamp when the camera orbits.
vec3 office(vec2 at, vec2 ray, float aa, float evening, float offset) {
	// Both layers repeat horizontally every 1.28 m. Keep the vertical
	// lookup inside its half of the atlas even at grazing angles.
	vec2 back = (at-ray*0.49)*0.78125;
	vec2 desk = (at-ray*0.16)*0.78125;
	vec2 shelf_uv = vec2(back.x+offset,clamp(1.9*0.78125-back.y,0.04,0.96)*0.5);
	vec2 desk_uv = vec2(desk.x+offset,0.5+clamp(1.68*0.78125-desk.y,0.04,0.96)*0.5);
	vec3 wall = texture(sorting_room,shelf_uv).rgb;
	vec4 counter = texture(sorting_room,desk_uv);
	vec3 room = mix(wall*0.49,counter.rgb,counter.a);
	vec2 p = vec2(fract(desk_uv.x)-0.5,desk.y-1.215*0.78125);
	float flame = 1.-smoothstep(0.012,0.019+aa,length(p*vec2(1.,0.44)));
	float halo = 0.003/(0.003+dot(p,p));
	float fire = 1.+0.042*sin(TIME*8.3)+0.029*sin(TIME*13.);
	room *= (0.65+0.62*evening)*vec3(1.,0.92,0.78);
	room += vec3(1.,0.51,0.14)*(0.36+evening)*fire*(flame*3.8+halo*0.57);
	return room;
}

// A second plane behind the counter moves more slowly as the camera orbits.
vec3 shop_room(vec2 at, vec2 ray, float aa, float business) {
	vec2 back = at-ray*0.41;
	vec3 oak = vec3(0.26,0.091,0.025);
	vec3 room;
	// The right sash holds three town signs and nine numbered bottles.
	// Redirect unearned bays to the empty fourth row of the same texture.
	if (business==6. && bottles!=0) {
		vec2 grid = clamp((pane-ray*0.023/extent)*vec2(4.,-3.38)+vec2(2.,1.304),vec2(0.),vec2(3.999,2.999));
		int col = int(grid.x);
		int id = int(grid.y)*3+col-1;
		vec2 uv = grid*0.25;
		if (col>0 && (bottles & (1<<max(0,id)))==0) {
			uv.y = (3.+fract(grid.y))*0.25;
		}
		return textureGrad(cider_window,uv,dFdx(grid)*0.25,dFdy(grid)*0.25).rgb*(0.98+0.36*dusk);
	}
	if (business!=5.) {
		// Eight bottles across four shelves, keeping the original spacing.
		room = texture(mercantile,back*vec2(7.3/8.,-3.9/4.)).rgb;
	} else {
		float fold = sin(back.x*45.);
		float drape = smoothstep(0.155,0.195,abs(fract(back.x*0.933)-0.5)+0.113*(back.y-1.16));
		room = mix(vec3(0.4,0.163,0.065),vec3(0.37,0.051,0.019)*(0.68+fold*0.26),drape);
	}
	vec2 front = at-ray*0.11;
	float x = fract(front.x*0.933+0.49)-0.5;
	float d = length(vec2(x,front.y-1.185));
	float shade = 1.-smoothstep(0.088,0.096+aa,abs(x)+max(0.,1.34-front.y)*0.55+max(0.,front.y-1.34)*2.);
	float stem = 1.-smoothstep(0.012,0.018+aa,abs(x));
	room = mix(room,oak*0.4,stem*step(front.y,1.19));
	room = mix(room,oak,1.-smoothstep(0.90,0.915+aa,front.y));
	room = mix(room,vec3(0.29,0.12,0.033),smoothstep(0.009,0.027,aa));
	room *= 0.64+0.95*dusk;
	return room+vec3(1.,0.52,0.14)*(0.4+dusk)*(0.013/(0.022+d*d*3.)+shade*1.45);
}

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pane_type = INSTANCE_CUSTOM.x;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pane = abs(NORMAL.x)>0.5 ? VERTEX.zy : VERTEX.xy;
	extent = abs(NORMAL.x)>0.5 ? s.zy : s.xy;
	warmth = fract(dot(INSTANCE_CUSTOM.yz,vec2(17.3,3.8)));
	// The dedication lights the depot lanterns from west to east.
	if (s.y<0.29) {
		// For the post lanterns, keep the ray origin relative to the wick.
		if (pane_type==0.) { world = VERTEX*s; }
		float delay = clamp((INSTANCE_CUSTOM.y+3.7)*0.5,0.,2.7);
		warmth = smoothstep(delay,delay+0.48,first_light);
		// The goods entrance carries the unlit wick in daylight.
		if (pane_type==0. && INSTANCE_CUSTOM.w<0.) { warmth *= smoothstep(.1,.9,dusk); }
	}
	// The four sashes facing west use warmth for the album row.
	if (pane_type==1.) { warmth = INSTANCE_CUSTOM.w-10.; }
	if (pane_type==2.) {
		warmth = charts[int(INSTANCE_CUSTOM.w)];
		if (NORMAL.x>0.5 || NORMAL.z< -0.5) { pane.x = -pane.x; }
	}
}
void fragment() {
	vec2 edge = (0.5-abs(pane))*extent;
	float aa = max(0.001,fwidth(edge.x)+fwidth(edge.y));
	float rim = min(edge.x,edge.y);
	float visible = smoothstep(0.011-aa*0.5,0.016+aa*0.5,rim);
	bool lantern = extent.y < 0.29;
	// Match the wooden rail at 1.47 on the west face. The six
	// side sashes have their own meeting rails inside the glass.
	bool bay = pane_type==1. && abs(extent.y-.72)<.001 && extent.x>.2;
	bool west = bay && warmth>=0.;
	if (west) {
		rim = min(rim,world.y-.978);
		visible = smoothstep(.011-aa*.5,.016+aa*.5,rim);
	}
	float crossbar = west ? abs(world.y-1.47) : abs(pane.y-0.09)*extent.y;
	if (extent.y>0.45) {
		visible *= smoothstep(0.008-aa*0.35,0.016+aa*0.35,crossbar);
	}
	float glow = 1.0 - min(1.,length(pane*vec2(1.25,1.75)));
	float sky = clamp((mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y+0.45,0.,1.);
	float lamp = lantern ? 1.55*warmth : 0.22+0.48*warmth;
	float light = visible*lamp*(0.38+1.4*glow);
	ALBEDO = mix(vec3(0.097,0.05,0.022),vec3(0.058,0.042,0.028)+sky*vec3(0.16,0.16,0.2),visible);
	EMISSION = vec3(1.,0.41+glow*0.13,0.094)*light*(lantern ? 1.2+dusk : 0.6+2.2*dusk);
	// Only the shop door panes are this narrow. The side windows keep
	// their shelves and reflections when the glazier fits a new door.
	int shop = clamp(int(pane_type)-3,0,2);
	int design = int(designs[shop]);
	if (lantern && pane_type==0. && aa<0.025) {
		// Project the wick onto the view ray so it stays in one place
		// through both panes at a corner. The guards sit on the glass.
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		float t = dot(world.xz,eye.xz)/max(0.05,dot(eye.xz,eye.xz));
		vec3 at = world-eye*t;
		float r = length(at.xz);
		float fire = sin(9.*TIME)*0.004+sin(17.*TIME)*0.002;
		float h = at.y+0.013;
		float flame = 1.-smoothstep(0.009,0.014+aa,length(vec2(r,(h-fire)*0.31))+h*0.104);
		float halo = 0.00066/(0.00066+r*r+h*h*0.45);
		float brass = 1.-smoothstep(0.,0.002+aa,max(h+0.029,r-0.016+min(0.,h+0.04)*0.59));
		vec2 p = abs(pane*extent);
		float guard = min(abs(p.x*1.37+p.y-0.087)*0.59,abs(p.y-0.081));
		float wire = 1.-smoothstep(0.001,0.0028+aa*0.45,guard);
		float detail = 1.-smoothstep(0.006,0.025,aa);
		float collar = 1.-smoothstep(0.002,0.003+aa,abs(h+0.043));
		vec3 metal = vec3(0.043,0.031,0.022)+vec3(0.32,0.14,0.035)*brass*(0.5+collar+0.69*halo);
		vec3 oil = vec3(1.,0.34,0.045)*(0.17+halo*2.45)+vec3(1.,0.78,0.41)*flame*6.;
		float clear = visible*(1.-wire)*(1.-brass);
		ALBEDO = mix(ALBEDO,mix(metal,ALBEDO*0.36,clear),detail);
		EMISSION = mix(EMISSION,oil*clear*warmth*(0.91+dusk),detail);
	} else if (pane_type>2.5 && extent.x<0.51 && design!=0) {
		vec2 pos = clamp(pane*vec2(1.,-1.)+0.5,vec2(0.),vec2(0.9999))*3.;
		int tile = int(pos.y)*3+int(pos.x);
		int color = (design >> (2*tile)) & 3;
		vec2 uv = (vec2(float(color),float(shop))+fract(pos))/3.;
		vec3 glass = textureGrad(glasswork,uv,dFdx(pos)/3.,dFdy(pos)/3.).rgb;
		// Preserve saturated colors as the room lights come up. A rolled
		// edge along the dark lead catches the sky when seen up close.
		float lead = 1.-smoothstep(0.035,0.14,max(glass.r,max(glass.g,glass.b)));
		vec2 slope = vec2(dFdx(lead),dFdy(lead))*(1.-smoothstep(0.002,0.009,aa));
		NORMAL = normalize(NORMAL-vec3(slope*0.62,0.));
		ALBEDO = glass*0.31+sky*sky*0.031+lead*0.047;
		EMISSION = glass*(0.58+0.47*dusk)*(0.77+glow*0.36);
	} else if (pane_type>1.5 && pane_type<2.5) {
		// The slot selects the same plate on all four sides of a lantern.
		vec2 uv = (pane*vec2(1.,-1.)+0.5)*vec2(0.79,0.85)+vec2(0.105,0.075);
		uv.x = (uv.x+warmth)/3.;
		vec3 enamel = texture(lanterns,uv).rgb;
		ALBEDO = enamel*0.26;
		EMISSION = enamel*(0.58+1.01*dusk)*(0.81+0.54*glow);
	} else if (pane_type>0.5) {
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec2 pos = abs(n.x)>0.5 ? world.zy : world.xy;
		vec2 ray = (abs(n.x)>0.5 ? eye.zy : eye.xy)/max(0.35,dot(eye,n));
		vec3 interior = pane_type>3.5 ? shop_room(pos,ray,aa,pane_type) : office(pos,ray,aa,dusk,abs(n.x)>0.5 ? 0.26 : 0.05);
		float joinery = abs(pane.x)*extent.x;
		if (extent.x>0.5) {
			visible *= smoothstep(0.012-aa*0.4,0.018+aa*0.4,joinery);
		}
		float glint = sky*sky*(0.045+0.21*(1.-dusk));
		ALBEDO = mix(vec3(0.28,0.134,0.036),vec3(0.023,0.034,0.045)+vec3(0.54,0.72,0.96)*glint,visible);
		// Keep the pools of lamplight legible when the shelves fall below a pixel.
		float spill = pane_type>3.5 ? 0.12+0.59*glow : 0.047+0.19*glow;
		EMISSION = visible*(interior+vec3(1.,0.38,0.07)*dusk*spill) * (pane_type>2.5 ? 0.61 : 1.);
		// The ten upright ticket-bay lights are .72 m tall. Leave the
		// narrow return edges, street shops and other depot sashes alone.
		if (bay && aa<.016) {
			float close = 1.-smoothstep(.006,.016,aa);
			// Slight bow in each sheet and streaks in the drawn glass.
			float wave = sin(pos.x*82.+pos.y*4.)*.003 + sin(pos.x*27.-pos.y*1.8)*.006;
			vec3 reflected = reflect(-eye,n);
			reflected.y += pane.y*.086 + wave;
			vec3 landscape = painted_sky(normalize(reflected));
			float grazing = 1.-clamp(dot(eye,n),0.,1.);
			float strength = (.145+.28*grazing*grazing)*(1.-.34*dusk);
			float border = min(rim,crossbar);
			float shade = smoothstep(.009,.048,border);
			float lip = 1.-smoothstep(.001,.003+aa,abs(border-.019));
			vec3 silver = landscape*strength + vec3(.108,.073,.038)*lip;
			vec3 through = EMISSION*(.62+.38*shade);
			EMISSION = mix(EMISSION,through+silver*visible,close);
			ALBEDO = mix(ALBEDO,vec3(.014,.021,.024),close*visible);
			// A rolled brass finger lift and two screw heads at the foot
			// of each sliding sash. Only shade the bottom strip up close.
			if (west && pane.y<-.36 && aa<.008) {
				vec2 q = vec2(abs(pane.x)*extent.x,world.y-.971);
				float r = length(vec2(max(q.x-.037,0.),q.y));
				float plate = 1.-smoothstep(.012-aa,.012+aa,r);
				float bead = 1.-smoothstep(.001,.003+aa,abs(r-.009));
				float screw = 1.-smoothstep(.002,.004+aa,length(q-vec2(.037,0.)));
				float roll = 1.-smoothstep(.003,.006+aa,abs(q.y-.001)+max(0.,q.x-.024));
				float line = 1.-smoothstep(.0005,.002+aa,abs(q.y-.003));
				float shine = .26+.45*bead+.38*roll+line*roll-.23*screw;
				float weight = plate*(1.-smoothstep(.003,.008,aa));
				ALBEDO = mix(ALBEDO,vec3(.56,.24,.045)*shine,weight);
				EMISSION = mix(EMISSION,vec3(.46,.22,.058)*shine,weight);
			}
		}
	}
	// Colored paper seals on the inside of the ticket bay transoms.
	if (postmarks!=0 && pane_type==1. && warmth>=-0.1 && pane.y>0.22) {
		int row = int(round(warmth));
		int col = clamp(int((pane.x+0.5)*3.),0,2);
		bool award = row==3 && postmarks==511;
		if (award || (postmarks & (1<<(row*3+col)))!=0) {
			vec2 at = vec2(pane.x-(award ? 0. : float(col-1)*0.30), (pane.y-0.347)*2.95);
			float r = length(at)*(award ? 0.54 : 1.);
			float blur = clamp(aa*2.,0.002,0.055);
			float disk = 1.-smoothstep(0.136-blur,0.14+blur,r);
			float rim = smoothstep(0.093-blur,0.101+blur,r);
			float gem = 1.-smoothstep(0.032-blur,0.049+blur,abs(at.x)+abs(at.y));
			vec3 dye = row==0 ? vec3(0.63,0.046,0.015) : (row==1 ? vec3(0.016,0.24,0.14) : vec3(0.018,0.11,0.31));
			if (award) {
				dye = vec3(0.49,0.115,0.016);
				gem = 1.-smoothstep(0.032-blur,0.046+blur,min(abs(at.x),abs(at.y))+r*0.21);
			}
			float glow = 0.;
			if (award && round_letters!=0) {
				// Two points per writer, clockwise from the top.
				for (int i=0; i<6; i++) {
					if ((round_letters & (1<<i))==0) { continue; }
					float angle = float(i)*1.04719755;
					vec2 local = at-vec2(sin(angle),cos(angle))*.165;
					float dot_r = length(local);
					if (nocturne.y>0. && (int(nocturne.x)==i || nocturne.x==6.)) {
						glow = max(glow,nocturne.y*(1.-smoothstep(.013,.060,dot_r)));
					}
					float spot = 1.-smoothstep(.028-blur,.042+blur,dot_r);
					gem = mix(gem,1.-smoothstep(.012,.03,dot_r),spot);
					rim *= 1.-spot;
					dye = mix(dye,vec3(.08,.025,.012),spot);
				}
			}
			vec3 seal = mix(dye,vec3(0.97,0.66,0.23),max(rim,gem));
			ALBEDO = mix(ALBEDO,seal,disk);
			EMISSION = mix(EMISSION,seal*(0.33+dusk*0.7)+vec3(1.8,1.1,.46)*glow,disk);
		}
	}
	ROUGHNESS = pane_type==2. ? 0.61 : 0.28;
}
