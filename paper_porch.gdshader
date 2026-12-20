shader_type spatial;
render_mode cull_disabled;
uniform float dusk;
uniform bool lit;
uniform bool furnished;
uniform bool asleep;
uniform int solo = -1;
uniform vec3 flame;
uniform sampler2D horizon : repeat_enable, filter_linear;
uniform sampler2D coat : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D paper : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
#include "res://painted_sky.gdshaderinc"

varying vec3 local_pos;
void vertex() {
	if (UV.x< -5.5 && UV.y>0.) {
		float rise = .5-.5*cos(TIME*2.21);
		VERTEX.y += (VERTEX.y-.569)*.044*rise*UV.y;
	}
	local_pos = VERTEX;
}

void fragment() {
	vec3 p = local_pos;
	vec3 n = abs((vec4(NORMAL,0.)*(VIEW_MATRIX*MODEL_MATRIX)).xyz);
	vec2 uv = n.y>.7 ? p.xz : (n.x>.7 ? p.zy : p.xy);
	if (p.z<.13 || abs(p.x)>.955) uv = uv.yx;
	// Use the fine noise channel instead of timber streaks on the coat.
	bool dog = UV.x< -5.5;
	vec2 fur = vec2(p.x+.22*p.z,p.y-.52*p.z+.18*p.x);
	float wear = dog ? texture(coat,fur*vec2(4.,17.)).r : texture(grain,uv*vec2(.44,1.74)).r;
	ALBEDO = COLOR.rgb*(.41+.92*wear);
	ROUGHNESS = .78;
	EMISSION = vec3(0.);
	if (UV.x>=0.) {
		ALBEDO = texture(paper,UV).rgb;
	} else if (dog) {
		vec3 side = normalize((vec4(NORMAL,0.)*(VIEW_MATRIX*MODEL_MATRIX)).xyz);
		float warmth = clamp(.5+.5*dot(side,vec3(.68,.68,.27)),0.,1.);
		float rim = 1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.);
		float contact = smoothstep(.569,.66,p.y);
		ALBEDO = COLOR.rgb*(.70+.6*wear)*(.50+.50*contact);
		ALBEDO *= .61+.57*warmth;
		EMISSION = vec3(.06,.028,.01)*rim*rim*warmth*contact;
		ROUGHNESS = .89;
		if (COLOR.g>.38 && p.x>-.11 && p.x<-.05 && p.y>.645 && p.y<.71 && p.z>.62) {
			METALLIC = .61;
			ROUGHNESS = .26;
			EMISSION += vec3(.19,.079,.012)*warmth;
		}
	} else if (UV.x< -4.5) {
		// The enamel shade catches light along its turned brass rims.
		float height = p.y-flame.y;
		float edging = min(abs(height-.078),abs(height-.15));
		float line = 1.-smoothstep(.001,.003+fwidth(height),edging);
		ALBEDO = mix(COLOR.rgb,vec3(.68,.36,.08),line)*.72;
		ROUGHNESS = .29;
		EMISSION = ALBEDO*(.06+.21*dusk);
	} else if (UV.x< -3.5) {
		// Project the wick onto the centre of the glass from any angle.
		// A narrow warm core leaves the cool rim and chimney visible.
		vec3 local_eye = normalize((vec4(VIEW,0.)*(VIEW_MATRIX*MODEL_MATRIX)).xyz);
		vec3 bulb = p-flame;
		float along = dot(bulb,local_eye);
		vec3 offset = bulb-along*local_eye;
		float height = bulb.y;
		float wick = length(offset*vec3(1.,.44,1.));
		float core = (1.-smoothstep(.004,.032,wick))*smoothstep(-.06,-.02,height)*(1.-smoothstep(.04,.075,height));
		float rim = pow(max(0.,1.-abs(dot(NORMAL,VIEW))),3.);
		float lip = smoothstep(.238,.25,height);
		ROUGHNESS = .19;
		ALBEDO = vec3(.11,.052,.019)+vec3(.21,.19,.14)*(rim+lip);
		EMISSION = vec3(.17,.062,.012)*(.42+.58*dusk)*(1.-smoothstep(.02,.14,height));
		EMISSION += vec3(1.,.57,.19)*core*(.64+1.06*dusk);
		EMISSION += vec3(.076,.064,.046)*rim;
	} else if (UV.x< -2.5) {
		// A slightly convex, silvered plate catches the painted panorama.
		vec2 along = p.xy-vec2(-.485,1.331);
		vec3 face = normalize(mat3((VIEW_MATRIX*MODEL_MATRIX))*vec3(.36*along,.99));
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,face);
		ray.y += .104;
		float rim = smoothstep(.88,1.,max(abs(along.x)/.291,abs(along.y)/.332));
		EMISSION = painted_sky(normalize(ray))*(.72+.21*wear)*(1.-.6*rim);
		ALBEDO *= .13;
		ROUGHNESS = .19;
	} else if (UV.x< -1.5) {
		METALLIC = .72;
		ROUGHNESS = .27;
	}
	// The bench library shares the porch surface. Its second UV component
	// carries the binding height, independent of dispatch order.
	if (UV.x< -1.15 && UV.x> -1.45) {
		float aa = max(.00016,.53*max(fwidth(p.x),fwidth(p.y)));
		float detail = 1.-smoothstep(.0011,.0036,aa);
		if (detail>0.) {
			float index = round((p.x+.795)/.055);
			float x = p.x+.795-.055*index;
			float y = p.y-.569;
			float h = UV.y;
			float edge = min(y,h-y);
			if (UV.x> -1.31) {
				float frame = min(abs(abs(x)-.016),abs(edge-.008));
				float line = min(frame,abs(edge-.036));
				float diamond = abs(abs(x)+.68*abs(y-.074)-.011);
				float gild = 1.-smoothstep(.00052-aa,.00102+aa,min(line,diamond));
				float leaf = gild*detail;
				ALBEDO = mix(ALBEDO,vec3(.93,.51,.118),leaf);
				METALLIC = .36*leaf;
				ROUGHNESS -= .39*leaf;
			} else {
				// I through VI in the cream cartouches.
				float v = y-h*.61;
				float stroke = abs(x);
				if (index==1.) stroke = abs(abs(x)-.003);
				if (index==2.) stroke = min(stroke,abs(abs(x)-.0055));
				if (index>2.5) {
					float offset = (4.-index)*.0023;
					stroke = abs(abs(x-offset)-.34*(v+.007));
					if (index!=4.) stroke = min(stroke,abs(x+3.*offset));
				}
				float ink = 1.-smoothstep(.0008-aa,.001+aa,max(stroke,abs(v)-.006));
				ALBEDO = mix(ALBEDO,vec3(.044,.012,.004),ink*detail);
			}
		}
	}
	if (asleep && UV.x> -1.5 && abs(p.y-.569)<.002) {
		vec2 seat = (p.xz-vec2(-.02,.50))*vec2(2.34,5.36);
		ALBEDO *= .29+.71*smoothstep(.48,1.15,length(seat));
	}
	// Soft contact with the boards, even on presets without ambient occlusion.
	if (furnished && p.y<.52) {
		float floor_weight = 1.-smoothstep(.17,.39,p.y);
		vec2 foot = abs(vec2(abs(p.x)-.73,abs(p.z-.436)-.162));
		float contact = 1.-smoothstep(.042,.15,length(foot));
		float seat = (1.-smoothstep(.70,.99,abs(p.x)))*(1.-smoothstep(.48,.82,p.z));
		ALBEDO *= (1.-.51*contact*floor_weight)*(1.-.44*seat);
	}
	ALBEDO *= 1.-.35*smoothstep(1.49,1.94,p.y)*(1.-smoothstep(.14,.47,p.z));
	// The light is confined to this one surface, including the newspaper.
	vec3 delta = p-flame;
	float pool = (UV.x>=0. ? .64 : 1.)/(1.+6.*dot(delta,delta));
	// The globe and reflector already include their own lighting.
	if (dog) pool *= .54;
	else if (UV.x< -3.5) pool = 0.;
	else if (UV.x< -1.5) pool *= .38;
	EMISSION += ALBEDO*(.15+(lit ? vec3(1.,.55,.23)*pool*(.29+1.70*dusk) : vec3(0.)));
	// Outline the furniture in score order. The host's coda lights the page.
	if (solo>=12) {
		// The last two measures bring the three selected voices together.
		int slot = clamp(int(round((p.x+.795)/.055)),0,5);
		if (((solo-12)&(1<<slot))!=0 && abs(p.x+.795-.055*float(slot))<.026 &&
				p.y>.5691 && p.y<.826 && p.z>.365 && p.z<.535)
			EMISSION += (vec3(.144,.051,.009)+ALBEDO*.72)*vec3(1.,.79,.51);
	} else if (solo>=6) {
		// A stripe of lamplight moves from volume to volume, left to right.
		float x = -.795+.055*float(solo-6);
		if (abs(p.x-x)<.026 && p.y>.5691 && p.y<.826 && p.z>.365 && p.z<.535)
			EMISSION += (vec3(.144,.051,.009)+ALBEDO*.72)*vec3(1.,.79,.51);
	} else if (solo>=0) {
		bool mirror = p.x<-.13 && p.x>-.84 && p.y>.93 && p.y<1.73 && p.z>.1265;
		bool seat = UV.x> -5.5 && abs(p.x)<.86 && p.y>.17 && p.y<.9 && p.z>.17;
		bool lamp = UV.x> -3.5 && abs(p.x-.764)<.182 && p.y>.86 && p.y<1.5 && p.z>.1265;
		bool page = p.x>-.056 && p.x<.529 && p.y>.959 && p.y<1.69 && p.z>.1265;
		if ((solo==0 && mirror) || (solo==1 && seat) || (solo==2 && lamp) || (solo>=3 && page)) {
			EMISSION += (vec3(.076,.029,.007)+ALBEDO*.54)*vec3(1.,.73,.42);
		}
	}
}
