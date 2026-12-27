shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap, repeat_enable;
uniform sampler2D lining : filter_linear_mipmap, repeat_disable;
uniform sampler2D steel : filter_linear_mipmap, repeat_enable;
uniform float hatch;
uniform sampler2D names : filter_linear_mipmap, repeat_disable;
instance uniform vec2 service_mark = vec2(-1.,0.);
instance uniform vec3 works = vec3(0.);
instance uniform vec3 glint = vec3(0.);
instance uniform vec3 inlays = vec3(0.);
varying vec3 local;
varying vec2 plate;

void vertex() {
	local = VERTEX;
	plate = abs(NORMAL.y)>.5 ? VERTEX.xz : (abs(NORMAL.x)>.5 ? VERTEX.zy : VERTEX.xy);
}

void fragment() {
	vec2 p = local.xy;
	ROUGHNESS = 0.54;
	METALLIC = 0.28;
	if (UV.x>3.5) {
		// Oil-darkened arch bars, folded leaf pack and journal lids.
		float grain = texture(steel,plate*vec2(2.3,3.4)).r;
		vec3 iron = vec3(.064,.053,.046);
		float brass = 0.;
		float edge = 0.;
		if (UV.x>8.5) {
			// Sun-polished top of the rolled angle, soot along its toe.
			float t = smoothstep(1.532,1.558,p.y);
			iron = mix(vec3(.026,.024,.023),vec3(.19,.152,.102),t*t);
			edge = smoothstep(1.553,1.558,p.y);
		} else if (UV.x>6.5) {
			bool sill = UV.x<7.5;
			vec2 d = vec2(UV.y,p.y-(sill ? .665 : 1.481));
			float half_width = sill ? .041 : .023;
			float radius = sill ? .013 : .009;
			float aa = clamp(fwidth(d.y),.001,.016);
			float border = half_width-abs(d.x);
			edge = 1.-smoothstep(.001,.005+aa,border);
			iron = mix(vec3(.026,.028,.032),vec3(.099,.073,.054),grain);
			// Two peened heads with a dark washer and a worn upper face.
			d.y -= sign(d.y)*(sill ? .046 : .024);
			float r = length(d);
			iron *= .38+.62*smoothstep(radius,radius*1.52+aa,r);
			brass = (1.-smoothstep(radius-aa,radius+aa,r))*(1.-smoothstep(.006,.016,aa));
			brass *= .41+.57*smoothstep(-radius,radius,d.y);
		} else if (UV.x>5.5) {
			float leaf = fract((p.y-.286)*23.4375);
			float fade = 1.-smoothstep(.012,.039,fwidth(p.y));
			iron = vec3(.114,.064,.032);
			iron *= mix(.8,.37+smoothstep(.04,.27,leaf)*.63,fade);
			edge = fade*smoothstep(.69,.96,leaf);
			brass = 1.-smoothstep(.068,.11,abs(UV.y));
		} else if (UV.x>4.5) {
			vec2 d = abs(vec2(UV.y*.122,p.y-.396));
			float aa = clamp(fwidth(p.y),.001,.009);
			float bevel = max(d.x-.048,d.y-.048);
			float lid = 1.-smoothstep(-aa,aa,bevel);
			iron *= .76+.65*lid;
			edge = lid*smoothstep(-.01,0.,bevel);
			brass = 1.-smoothstep(.006-aa,.006+aa,abs(p.y-.444));
			brass += 1.-smoothstep(.008-aa,.008+aa,length(d-vec2(.031,.024)));
		}
		ALBEDO = (mix(iron,vec3(.58,.249,.047),brass)+vec3(.1,.073,.049)*edge)*(.67+grain);
		METALLIC = .46+.28*brass;
		ROUGHNESS = .69-.21*grain-.18*brass;
	} else if (UV.x>2.5) {
		// The ballast map stores fractured edges and two slopes. Keep
		// the chip normals in the tender frame through curves.
		vec3 grain = texture(chips,(local.xz+local.y*vec2(.24,-.28))*vec2(.67,.86)).rgb;
		vec2 slope = (grain.gb-.5)*1.4;
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(slope.x,0.,slope.y));
		float flake = grain.r*grain.r;
		ALBEDO = vec3(.039,.044,.054)*UV.y*(.24+flake*2.1);
		ROUGHNESS = .78-.46*flake;
		SPECULAR = .38;
		METALLIC = 0.;
	} else if (UV.x<0.5) {
		ALBEDO = vec3(0.19,0.056,0.022)*(0.18+texture(wood,p*vec2(0.32,0.92)).r);
		ROUGHNESS = 0.84;
		METALLIC = 0.;
		// Fit the brass strip and three event studs between the existing
		// sill straps. Reverse the lettering on the platform side.
		if (service_mark.x>=0. && UV.y>.5) {
			vec2 pos = vec2(p.x*sign(local.z),.665-p.y);
			float aa = clamp(fwidth(pos.y),.0004,.02);
			float city = service_mark.x;
			vec3 lacquer = city<.5 ? vec3(.27,.028,.012) : (city<1.5 ? vec3(.009,.12,.067) : (city<2.5 ? vec3(.024,.055,.23) : vec3(.148,.019,.087)));
			float gilt;
			float coverage;
			if (abs(pos.x)<.5) {
				vec2 uv = pos/vec2(.94,.147)+.5;
				uv.y = (uv.y+city)*.25;
				gilt = texture(names,uv).r;
				vec2 d = abs(pos)-vec2(.45,.054);
				float edge = length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
				coverage = 1.-smoothstep(.012-aa,.012+aa,edge);
			} else {
				float stud = clamp(round((abs(pos.x)-.75)/.116),-1.,1.);
				float r = length(vec2(abs(pos.x)-.75-stud*.116,pos.y));
				bool won = (int(service_mark.y) & (1 << int(stud+1.)))!=0;
				coverage = 1.-smoothstep(.043-aa,.043+aa,r);
				gilt = smoothstep(.03-aa,.03+aa,r);
				if (won) gilt = max(gilt,1.-smoothstep(.019-aa,.019+aa,r));
				else lacquer = vec3(.022,.013,.009);
			}
			vec3 gold = vec3(.97,.54,.125)*(.93-3.6*pos.y);
			ALBEDO = mix(ALBEDO,mix(lacquer,gold,gilt),coverage);
			EMISSION = gold*(.22*gilt*coverage);
			METALLIC = coverage*(.22+.32*gilt);
			ROUGHNESS -= coverage*.46;
		}
	} else {
		// Worn blue-black enamel over rolled steel on the walls and tank.
		vec4 sheet = texture(steel,plate*vec2(1.7,2.1));
		float wear = smoothstep(.48,.98,sheet.a);
		ALBEDO = mix(vec3(.025,.030,.041),vec3(.078,.045,.026),wear)*(.54+sheet.r);
		ROUGHNESS = .61+wear*.15-.29*sheet.r;
		METALLIC = .48;
		// Cool skylight at grazing angles and a brighter rolled lip.
		float rim = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
		EMISSION = vec3(.028,.035,.048)*(.12+rim*rim)*(.49+sheet.r);
		if (UV.x>1.5) {
			// Three inset maker plates fit between the four iron straps.
			if (local.y>1.43 && abs(local.z)>.48 && abs(p.x+.3275)<.57) {
				float bay = round((p.x+.3275)/.38);
				float id = bay<-.5 ? works.x : (bay>.5 ? works.z : works.y);
				if (id>0.) {
					vec2 d = abs(p-vec2(bay*.38-.3275,1.481));
					float aa = clamp(fwidth(p.y),.001,.02);
					float edge = max(d.x*.32,d.y);
					float rim_mask = 1.-smoothstep(.036-aa,.036+aa,edge);
					float enamel = smoothstep(.024-aa,.024+aa,edge);
					float pin = 1.-smoothstep(.014-aa,.014+aa,d.x+d.y);
					vec3 paint = id<1.5 ? vec3(.018,.31,.164) : vec3(.024,.14,.48);
					vec3 tag = mix(paint,vec3(.84,.47,.12),max(pin,enamel));
					ALBEDO = mix(ALBEDO,tag*(.67+sheet.r),rim_mask);
					ROUGHNESS = mix(ROUGHNESS,.26,rim_mask);
				}
			}
			float lip = local.y-UV.y;
			ALBEDO += vec3(.09,.078,.054)*smoothstep(-.012,0.,lip)*sheet.r;
		} else if (UV.y<-.5) {
			// A worn flange and eight bolts around the filler. Fold into
			// one quadrant, then measure to an axial and diagonal bolt.
			vec2 d = abs(local.xz-vec2(hatch,0.));
			float radius = length(d);
			float aa = clamp(fwidth(radius),.001,.018);
			float ring = 1.-smoothstep(.267-aa,.267+aa,radius);
			vec2 q = vec2(max(d.x,d.y),min(d.x,d.y));
			float bolt = min(length(q-vec2(.236,0.)),length(q-vec2(.16688)));
			float bolt_light = (1.-smoothstep(.013-aa,.013+aa,bolt))*(1.-smoothstep(.005,.018,aa));
			ALBEDO += vec3(.102,.086,.066)*sheet.r*(ring+bolt_light*4.);
			ALBEDO *= .26+.74*smoothstep(.20,.231,radius);
		} else if (UV.y>0.5) {
			// Read from the front of each side, with the same orientation
			// on both banks. One filtered mask includes the rivets and rules.
			vec2 st = vec2(p.x*sign(local.z)*0.5,(1.06-p.y)/0.75)+0.5;
			// The handling workshop supplies the tank enamel. Retain the grain and gold leaf.
			if (works.x>0.) {
				vec3 tint = works.x<1.5 ? vec3(.009,.125,.075) : vec3(.012,.063,.18);
				ALBEDO = mix(ALBEDO,tint*(.44+sheet.r),.88-.4*wear);
				ROUGHNESS -= .12;
			}
			float gold = texture(lining,st).r;
			ALBEDO = mix(ALBEDO,vec3(.86,.48,.13)*(.78+.44*sheet.r),gold);
			ROUGHNESS = mix(ROUGHNESS,.35,gold);
			EMISSION += vec3(.091,.045,.012)*gold;
			// Enamel behind the three gold stars in tests/tender.py.
			// Keep the hand-painted star and give the glass a brass bezel.
			if (inlays.x>0.) {
				vec2 pix = st*vec2(1024.,384.);
				float dx = pix.x-512.;
				bool middle = abs(dx)<200.;
				vec2 d = middle ? vec2(dx,pix.y-279.) : vec2(abs(dx)-437.,pix.y-192.);
				float id = middle ? inlays.y : (dx<0. ? inlays.x : inlays.z);
				float r = abs(d.x)+abs(d.y);
				float aa = clamp(fwidth(r),1.,12.);
				if (id>0. && r<44.) {
					float edge = 1.-smoothstep(32.-aa,32.+aa,r);
					float glass = 1.-smoothstep(27.-aa,27.+aa,r);
					vec3 color = id<1.5 ? vec3(.66,.021,.011) : (id<2.5 ? vec3(.015,.47,.19) : vec3(.025,.19,.91));
					vec3 jewel = mix(vec3(.78,.45,.14),color*(.87-.012*d.y),glass);
					ALBEDO = mix(ALBEDO,jewel,edge*(1.-gold));
					EMISSION += jewel*edge*(1.-gold)*.32;
					float pulse = middle ? glint.y : (dx<0. ? glint.x : glint.z);
					EMISSION += pulse*edge*(color*.85+vec3(.74,.56,.23)*gold);
					ROUGHNESS = mix(ROUGHNESS,.18,edge);
				}
			}
		}
	}
}
