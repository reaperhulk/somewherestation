shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap, repeat_enable;
uniform sampler2D lining : filter_linear_mipmap, repeat_disable;
uniform sampler2D steel : filter_linear_mipmap, repeat_enable;
uniform float hatch;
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
	if (UV.x>2.5) {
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
			float glint = (1.-smoothstep(.013-aa,.013+aa,bolt))*(1.-smoothstep(.005,.018,aa));
			ALBEDO += vec3(.102,.086,.066)*sheet.r*(ring+glint*4.);
			ALBEDO *= .26+.74*smoothstep(.20,.231,radius);
		} else if (UV.y>0.5) {
			// Read from the front of each side, with the same orientation
			// on both banks. One filtered mask includes the rivets and rules.
			vec2 st = vec2(p.x*sign(local.z)*0.5,(1.06-p.y)/0.75)+0.5;
			float gold = texture(lining,st).r;
			ALBEDO = mix(ALBEDO,vec3(.86,.48,.13)*(.78+.44*sheet.r),gold);
			ROUGHNESS = mix(ROUGHNESS,.35,gold);
			EMISSION += vec3(.091,.045,.012)*gold;
		}
	}
}
