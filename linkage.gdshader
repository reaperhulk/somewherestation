shader_type spatial;

uniform bool round_stock;
uniform sampler2D rolled : filter_linear_mipmap, repeat_enable;
varying flat int part;
varying vec3 local;
varying flat float cap;

void vertex() {
	part = INSTANCE_ID % 6;
	if (round_stock) {
		// CylinderMesh runs along Y. Put the pins on Z and piston on X.
		if (part==5) {
			VERTEX = VERTEX.yzx;
			NORMAL = NORMAL.yzx;
		} else {
			VERTEX = VERTEX.zxy;
			NORMAL = NORMAL.zxy;
			if (part>=2) {
				// Ease the four corners of the rod ends and crosshead.
				vec2 p = abs(VERTEX.xy);
				float bevel = part==4 ? .14 : .012;
				float x = p.x>.35 ? .5 : (p.x>.1 ? .5-bevel : 0.);
				float y = p.y>.35 ? .5 : (p.y>.1 ? .36 : 0.);
				VERTEX.xy = sign(VERTEX.xy)*vec2(x,y);
			}
		}
	}
	local = VERTEX;
	cap = abs(NORMAL.z);
}

void fragment() {
	vec3 steel = vec3(.51,.48,.44);
	vec3 brass = vec3(.76,.37,.086);
	vec3 iron = vec3(.072,.052,.039);
	vec3 paint = part<2 ? brass : steel;
	float aa = clamp(fwidth(local.y)*.55,.003,.49);
	float rough = .3;
	if (cap>.99 && part!=5) {
		if (part==2 || part==3) {
			float edge = abs(local.y);
			float end = 1.-smoothstep(.39,.45,abs(local.x));
			float groove = 1.-smoothstep(.11-aa,.18+aa,edge);
			paint *= .76+.54*smoothstep(.28,.45,edge)-groove*end*.54;
			if (round_stock) {
				float rim = abs(edge-.165);
				float lip = 1.-smoothstep(.006,.024+aa,rim);
				paint += steel*(lip*end*.55*sign(local.y));
				rough += groove*end*.18;
			}
		} else {
			float r = length(local.xy);
			float nut = max(abs(local.x),dot(abs(local.xy),vec2(.5,.8660254)));
			paint = mix(iron,paint,smoothstep(.32-aa,.34+aa,r));
			paint = mix(steel*1.25,paint,smoothstep(.215-aa,.24+aa,nut));
			if (round_stock) {
				float bright = 1.-smoothstep(.012,.02+aa,abs(r-.426));
				paint += vec3(.26,.19,.12)*bright;
				paint *= .62+.38*smoothstep(.005,.02+aa,abs(nut-.185));
				paint = mix(iron,paint,smoothstep(.074-aa,.09+aa,r));
			} else {
				paint *= .54+.46*smoothstep(.02,.095+aa,r);
			}
		}
	}
	if (round_stock) {
		float grain = texture(rolled,local.xy*vec2(part==3 ? 2. : .5,.7)).r;
		paint *= .72+.56*grain;
		rough += .18*(grain-.5);
	}
	float sky = (mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL))).y;
	float glint = pow(max(0.,1.-abs(sky-.35)),8.);
	ALBEDO = paint*(.62+.76*glint);
	EMISSION = paint*(.057+.24*glint);
	METALLIC = .68;
	ROUGHNESS = rough;
}
