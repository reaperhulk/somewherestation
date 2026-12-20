shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform bool rain;
uniform int stars = 1;
uniform float music = -1.;
varying flat float tag;
varying vec2 p;
void vertex() {
	tag = UV.x;
	p = VERTEX.xy;
	if (tag==3. || tag==4.) {
		float t = music<0. ? TIME : music;
		float pulse = t*(music<0. ? 3. : TAU);
		VERTEX.x += music<0. ? .026*sin(1.5*t) : mix(-.079,.043,smoothstep(6.,11.,t));
		if (tag==3.) {
			VERTEX.y += .037*abs(sin(pulse))*(music<0. ? 1. : 1.-smoothstep(10.,11.,t));
		} else {
			VERTEX.y += .013*sin(pulse*.5);
			VERTEX.y += sin(pulse)*.022*smoothstep(.024,.079,abs(p.x));
		}
	}
}
void fragment() {
	vec3 dye = COLOR.rgb;
	float t = music<0. ? TIME : music;
	if (tag==1.) {
		float height = smoothstep(.026,.247,p.y);
		vec3 sky = mix(vec3(1.,.56,.13),vec3(.49,.065,.03),height);
		float r = length(p-vec2(.072,.175));
		float blur = max(fwidth(r),.0006);
		sky += vec3(1.,.77,.42)*(1.-smoothstep(.046-blur,.046+blur,r)+.24*exp(-18.*r));
		vec2 q = rain ? vec2(p.x*90.-p.y*21.,p.y*12.+t*1.8) : vec2(p.x*9.-t,p.y*109.);
		if (rain) {
			q.y += fract(sin(floor(q.x)*52.73)*327.5);
		} else {
			q.y += .48*sin(t*2.7+p.x*27.);
			q.x += fract(sin(floor(q.y)*37.13)*314.7);
		}
		float streak = 1.-smoothstep(.035,.095,length((fract(q)-.5)*(rain ? vec2(1.,.53) : vec2(.29,1.))));
		sky += streak*.23;
		ALBEDO = sky*.18;
		EMISSION = sky*(.76+.027*sin(8.*t)+.018*sin(13.*t));
	} else if (tag==5. || tag==10.) {
		// One brass star for each premiere. Work in millimetres on the
		// face of the lintel, leaving the mitres and returns bare.
		vec2 mm = p*1000.;
		float aa = clamp(.55*length(fwidth(mm)),.35,5.);
		vec2 uv = tag==5. ? p.yx : p;
		float wood = texture(grain,uv*vec2(2.,6.)).r;
		float line;
		float lit;
		if (tag==10.) {
			float cell = clamp(round(mm.x/72.+3.5),0.,7.);
			vec2 q = abs(vec2(mm.x-72.*(cell-3.5),mm.y-254.5));
			float rose = min(.34*max(q.x,q.y)+min(q.x,q.y)-3.1,
				max(q.x,q.y)+.43*abs(q.x-q.y)-4.7);
			float rule = max(abs(q.y)-.86,14.-q.x);
			line = min(rose,rule);
			lit = q.x<12. && cell>=float(stars) ? .13 : 1.;
		} else {
			vec2 q = abs(vec2(abs(mm.x)-334.,mm.y-136.));
			vec2 head = q-vec2(0.,94.);
			line = min(abs(q.x-10.)-1.45,length(head)-5.);
			lit = 1.-.8*(1.-smoothstep(.3,1.3,q.x))*(1.-smoothstep(3.,4.,abs(head.y)));
		}
		float foil = 1.-smoothstep(-aa,aa,line);
		vec3 gilt = vec3(.95,.51,.116)*lit;
		ALBEDO = mix(dye*(.77+wood),gilt,foil);
		ROUGHNESS = .58-.29*foil;
		METALLIC = .06+.49*foil;
		EMISSION = mix(dye*.14,gilt*.78,foil);
	} else if (tag==0.) {
		bool gold = dye.g>.22;
		ALBEDO = dye*(gold ? 1. : .62+texture(grain,p*vec2(2.,6.)).r);
		ROUGHNESS = gold ? .32 : .58;
		METALLIC = gold ? .56 : .04;
		EMISSION = dye*(gold ? .26 : .08);
	} else {
		if (tag>=7.) {
			float row = tag-7.;
			vec2 local = vec2(abs(p.x),p.y)-vec2(.149+.056*row,.108+.026*row);
			vec2 fruit = abs(local);
			float r = min(length(fruit-vec2(.021,0.)),length(fruit-vec2(0.,.021)));
			dye = mix(dye,vec3(.85,.09,.015),1.-smoothstep(.003,.005,r));
		}
		float pleat = tag==6. ? .64+.34*cos(p.x*284.+p.y*18.) : 1.;
		ALBEDO = dye*.49;
		EMISSION = dye*pleat*.62;
	}
}
