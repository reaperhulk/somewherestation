shader_type spatial;

instance uniform vec4 bell_pose = vec4(1.,0.,1.,0.);

instance uniform vec2 valve_pose = vec2(1.,0.);

instance uniform float pump_lift = 0.;

uniform sampler2D rolled : filter_linear_mipmap, repeat_enable;
uniform sampler2D badge : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 casting;
varying flat float finish;

void vertex() {
	casting = VERTEX;
	// The stationary number face sits between the bell and valve tags.
	finish = float(COLOR.a>=.75 && COLOR.a<.79);
	if (COLOR.a>.54 && COLOR.a<.61) {
		finish = COLOR.a<.57 ? 5. : (COLOR.a<.59 ? 6. : 7.);
	} else if (COLOR.a>.62 && COLOR.a<.70) {
		finish = COLOR.a<.65 ? 9. : 4.;
	} else if (COLOR.a>.71 && COLOR.a<.73) {
		finish = 8.;
	} else if (COLOR.a>.99 && COLOR.a<.999) {
		// Match the tangent of the curved crown between folded seams.
		finish = VERTEX.y>2.1 ? 3. : 2.;
		if (finish==2.) NORMAL = normalize(vec3(0.,1.,.62*VERTEX.z));
	} else if (COLOR.a<0.75) {
		vec2 turn = COLOR.a>0.25 ? bell_pose.xy : bell_pose.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		vec2 pin = vec2(-0.81,1.839);
		VERTEX.xy = pin + rotation*(VERTEX.xy-pin);
		NORMAL.xy = rotation*NORMAL.xy;
	} else if (COLOR.a>=.79 && COLOR.a<.96) {
		// Turn the lever and the near end of the cord. The cab end stays put.
		mat2 turn = mat2(valve_pose,vec2(-valve_pose.y,valve_pose.x));
		vec2 pivot = vec2(.145,2.102);
		if (COLOR.a<.88) {
			VERTEX.xy = pivot + turn*(VERTEX.xy-pivot);
			NORMAL.xy = turn*NORMAL.xy;
		} else {
			// Keep both rings perpendicular to the taut cord as it slides in.
			vec2 eye = pivot + turn*(vec2(.239,1.961)-pivot);
			vec2 guide = vec2(.330,1.985);
			vec2 dir = normalize(guide-eye);
			NORMAL.xy = vec2(-dir.y,dir.x)*sign(NORMAL.y)*length(NORMAL.xy);
			VERTEX.xy = (VERTEX.x<.29 ? eye : guide)+.006*NORMAL.xy;
		}
	} else if (COLOR.a>.96 && COLOR.a<.99) {
		VERTEX.y += pump_lift;
	}
}

#include "res://polished_metal.gdshaderinc"

void fragment() {
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	if (finish==1.) {
		vec2 face = vec2(casting.z,1.19-casting.y)/.17+.5;
		vec3 paint = texture(badge,face).rgb;
		float gold = smoothstep(.05,.38,paint.g);
		polished_metal(paint,reflection.y,ALBEDO,EMISSION);
		EMISSION += paint*(.14+.36*gold);
		METALLIC = .14+.42*gold;
		ROUGHNESS = .39-.12*gold;
	} else if (finish>=2. && finish<4.) {
		vec2 p = casting.xz-vec2(1.,0.);
		vec2 q = abs(p);
		float aa = clamp(.55*max(fwidth(p.x),fwidth(p.y)),.0005,.035);
		float fine = 1.-smoothstep(.004,.016,aa);
		vec4 grain = texture(rolled,p*vec2(.95,1.65));
		float wear = smoothstep(.33,.89,grain.a);
		float edge;
		vec2 screw;
		float leaf = 0.;
		float red = 0.;
		if (finish>2.5) {
			// Clipped rule and compass rose on the rain cover.
			edge = min(.267-q.x,.192-q.y);
			float rule = max(.023-edge,(q.x+q.y-.384)*.707);
			float star = min(.31*max(q.x,q.y)+min(q.x,q.y)-.041,
				max(q.x,q.y)+.29*abs(q.x-q.y)-.064);
			leaf = 1.-smoothstep(-aa,aa,min(star,abs(rule)-.0028));
			red = 1.-smoothstep(-aa,aa,min(q.x+q.y-.026,abs(rule+.012)-.003));
			screw = q-vec2(.213,.138);
		} else {
			edge = min(min(.665-q.x,.625-q.y),abs(q.x-.409)-.012);
			edge = min(edge,max(q.x-.263,q.y-.188));
			screw = vec2(min(abs(q.x-.374),abs(q.x-.634)),p.y-.095*round(p.y/.095));
		}
		float head = (1.-smoothstep(.009-aa,.009+aa,length(screw)))*fine;
		float slot = 1.-smoothstep(.001-aa,.001+aa,abs(screw.x+.6*screw.y));
		vec3 tin = vec3(.061,.069,.083)*(.45+1.12*grain.r);
		tin = mix(tin,vec3(.113,.073,.051),wear*.57);
		tin *= .49+.51*smoothstep(.002,.052,edge);
		float gold = leaf*(1.-.56*wear);
		tin = mix(tin,vec3(.74,.39,.105),gold);
		tin = mix(tin,vec3(.39,.029,.018),red);
		tin = mix(tin,vec3(.43,.31,.183)*(1.-.89*slot-29.*screw.y),head);
		polished_metal(tin,reflection.y,ALBEDO,EMISSION);
		EMISSION += tin*(.08+.28*gold);
		METALLIC = .55;
		ROUGHNESS = .48+.16*wear-.19*gold-.12*head;
	} else if (finish==9.) {
		// Blued steam jacket. The maker's sunrise faces the running board.
		vec2 p = vec2(casting.x+1.269,casting.y-1.3615);
		float aa = clamp(.55*length(fwidth(p)),.0003,.013);
		float fine = 1.-smoothstep(.002,.007,aa);
		vec4 grain = texture(rolled,p*3.7+casting.z);
		float edge = .0725-abs(p.y);
		float rules = min(abs(edge-.009)-.0018,abs(edge-.015)-.0007);
		vec2 q = vec2(p.x,p.y*1.32);
		float radius = length(q);
		float rim = min(abs(radius-.054)-.002,abs(radius-.048)-.0008);
		vec2 sky = vec2(abs(q.x),q.y+.008);
		float sun = max(length(sky)-.017,-sky.y);
		float rays = abs(sky.x*.7071-sky.y*.7071);
		rays = min(rays,min(sky.x,min(abs(sky.x*.92388-sky.y*.38268),abs(sky.x*.38268-sky.y*.92388))));
		rays = max(max(.022-length(sky),length(sky)-.041),max(.003-sky.y,rays-.0017));
		float lake = max(abs(q.y+.009)-.0017,abs(q.x)-.038);
		lake = min(lake,max(abs(q.y+.017)-.0015,abs(q.x)-.028));
		lake = min(lake,max(abs(q.y+.025)-.0012,abs(q.x)-.017));
		float gold = (1.-smoothstep(-aa,aa,min(rules,min(rim,min(rays,min(lake,sun))))))*fine;
		float wear = smoothstep(.42,.93,grain.a);
		vec3 paint = mix(vec3(.05,.083,.088),vec3(.032,.012,.014),1.-smoothstep(.051-aa,.051+aa,radius));
		paint *= (.31+1.42*grain.r)*(.42+.58*smoothstep(0.,.033,edge));
		paint = mix(paint,vec3(.97,.58,.17)*(.68+.66*grain.r),gold*(1.-.44*wear));
		polished_metal(paint,reflection.y,ALBEDO,EMISSION);
		EMISSION += paint*.21;
		METALLIC = .44+.23*gold;
		ROUGHNESS = .38+.24*wear-.11*gold;
	} else if (finish==8.) {
		// Draw the slotted brass chimney and its spun rain cap in the
		// same opaque surface. Fade the slots before they alias.
		vec2 p = casting.xz+vec2(1.59,0.);
		float aa = clamp(.55*max(length(fwidth(p)),fwidth(casting.y)),.00025,.012);
		float detail = 1.-smoothstep(.003,.009,aa);
		vec4 wear = texture(rolled,p*3.+casting.y);
		vec3 brass = vec3(.63,.285,.071)*(.48+.93*wear.r);
		float hole = 0.;
		if (casting.y<2.025) {
			float h = casting.y-1.992;
			float x = (fract(atan(p.y,p.x)*1.909859+.5)-.5)*.03194;
			float d = length(vec2(x,max(abs(h)-.010,0.)))-.0076;
			hole = detail*(1.-smoothstep(-aa,aa,d));
			float edge = detail*(1.-smoothstep(0.,.003+aa,abs(d)));
			brass *= .33+.46*(1.-smoothstep(-.018,.024,h));
			brass *= 1.+edge*(.36-34.*h);
		} else {
			float r = length(p);
			float line = min(abs(r-.079),abs(r-.028));
			brass *= 1.-.63*detail*(1.-smoothstep(.0008,.002+aa,line));
		}
		polished_metal(brass,reflection.y,ALBEDO,EMISSION);
		ALBEDO *= 1.-hole;
		EMISSION = mix(EMISSION,vec3(.69,.166,.015)*(.85+.15*sin(TIME*4.6)),hole);
		METALLIC = .67*(1.-hole);
		ROUGHNESS = .31+.18*wear.a;
	} else if (finish>=5.) {
		vec2 radial = casting.xz+vec2(1.18,0.);
		float h = casting.y;
		vec2 dx = fwidth(radial);
		float aa = max(.00025,.55*max(fwidth(h),max(dx.x,dx.y)));
		float fine = 1.-smoothstep(.002,.009,aa);
		if (finish==7.) {
			// Alternating over-under wires in a recessed, blackened hoop.
			vec2 weave = vec2(radial.x+radial.y,radial.x-radial.y)*44.;
			vec2 cell = abs(fract(weave+.5)-.5);
			float top = mod(dot(floor(weave+.5),vec2(1.)),2.);
			float ridge = mix(cell.x,cell.y,top);
			float strand = min(cell.x,cell.y);
			float blur = min(.36,aa*65.);
			float wire = 1.-smoothstep(.122-blur,.122+blur,strand);
			float shine = (1.-smoothstep(.0,.125,strand))*(1.-.6*smoothstep(.0,.116,ridge));
			float edge = length(radial);
			float rim = smoothstep(.129-aa,.129+aa,edge);
			float steel = mix(.041,.006+wire*(.052+.16*shine),fine);
			steel *= 1.-.71*smoothstep(.089,.137,edge);
			vec3 paint = mix(vec3(.86,.91,1.)*steel,vec3(.24,.128,.061),rim);
			polished_metal(paint,reflection.y,ALBEDO,EMISSION);
			ROUGHNESS = .56;
			METALLIC = .37;
		} else {
			// Cylindrical projection. Integer repeats close the seam.
			float angle = atan(radial.y,radial.x)*.15915494;
			vec4 grain = texture(rolled,vec2(4.*angle,h*1.6));
			float wear = smoothstep(.28,.85,grain.a);
			vec3 paint;
			if (finish==6.) {
				float edge = .025-abs(h-2.07);
				float line = 1.-smoothstep(.001-aa,.001+aa,abs(edge-.006));
				vec2 stud = vec2((fract(angle*16.)-.5)*.117,h-2.07);
				float stain = 1.-smoothstep(.014,.029,length(stud));
				paint = mix(vec3(.29,.089,.032),vec3(.069,.102,.076),wear*.84);
				paint = mix(paint,vec3(.92,.48,.115),line*fine);
				paint *= (1.-.72*stain)*(.53+.83*grain.r);
				ROUGHNESS = .32+.26*wear;
			} else {
				float r = length(radial);
				float crown = step(2.23,h);
				float seam = min(abs(h-2.113),abs(h-2.186));
				float ring = (1.-smoothstep(.0016-aa,.0016+aa,seam))*fine;
				float smoke = (1.-smoothstep(.144,.18,r))*crown;
				paint = mix(vec3(.025,.028,.037),vec3(.127,.067,.039),.58*wear);
				paint = mix(paint,vec3(.29,.119,.047),crown);
				paint *= (.24+1.36*grain.r)*(1.-.94*smoke);
				paint = mix(paint,vec3(.42,.218,.067),ring*(1.-wear));
				ROUGHNESS = .44+.19*wear+.17*smoke;
			}
			polished_metal(paint,reflection.y,ALBEDO,EMISSION);
			METALLIC = .59-.25*wear;
		}
	} else {
		// Oblique projection in the rest pose keeps the brushing attached
		// to the bell, whistle lever and pump as they move.
		vec2 uv = casting.xy + casting.z*vec2(.71,-.61);
		vec4 grain = texture(rolled,uv*1.8);
		float gilded = smoothstep(.04,.45,COLOR.r-COLOR.b);
		float fine = 1.-smoothstep(.012,.045,length(fwidth(uv)));
		float tarnish = smoothstep(.41,.94,grain.a)*fine;
		vec3 metal = COLOR.rgb*(.69+.61*grain.r);
		metal *= 1.-tarnish*vec3(.32,.40,.48);
		if (finish==4.) {
			// The two exposed cheeks share a gilt cartouche. A mirrored
			// projection avoids seams where the line rolls out of sight.
			vec2 p = abs(vec2(abs(casting.x+.1525)-.2975, casting.y-1.792));
			float aa = clamp(.55*max(fwidth(casting.x),fwidth(casting.y)),.0004,.012);
			float edge = .081-p.y;
			float band = min(abs(edge-.012)-.0025,abs(edge-.020)-.0011);
			float dist = length(p);
			float ring = min(abs(dist-.041)-.0022,abs(dist-.035)-.001);
			vec2 q = vec2(max(p.x,p.y),min(p.x,p.y));
			float star = min(q.y+.39*q.x-.012,(q.x-.56*q.y)-.008);
			float scroll = abs(p.y-.018+.16*(p.x-.077))-.0017;
			scroll = max(scroll,max(.042-p.x,p.x-.142));
			float diamond = abs(p.x-.093)+p.y*1.45-.014;
			float ink = min(min(band,ring),min(star,min(scroll,diamond)));
			float leaf = (1.-smoothstep(-aa,aa,ink))*(1.-smoothstep(.003,.009,aa))*(1.-.47*tarnish);
			metal *= (.48+.65*smoothstep(0.,.027,edge))*(.88+.29*grain.r);
			metal = mix(metal,vec3(.018,.041,.044),1.-smoothstep(.038-aa,.038+aa,dist));
			metal = mix(metal,vec3(.95,.542,.132)*(.72+.54*grain.r),leaf);
			gilded = leaf;
		}
		polished_metal(metal,reflection.y,ALBEDO,EMISSION);
		float ground = smoothstep(.09,.54,-reflection.y);
		EMISSION += (metal+.06)*vec3(.21,.103,.042)*ground;
		METALLIC = .66-.21*tarnish;
		ROUGHNESS = clamp(.43-.13*gilded+.23*tarnish+.32*(.5-grain.r),.19,.61);
	}
}
