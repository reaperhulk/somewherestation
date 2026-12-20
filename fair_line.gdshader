shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cuts : filter_linear_mipmap, repeat_disable;

uniform vec2 solo = vec2(0.);

void vertex() {
	if (UV2.x > .5) {
		// A gust crosses the street. The stitched edge stays on the cord.
		float gust = TIME*2.6 - VERTEX.x*1.84;
		float phase = gust + UV.y*2.3 + UV.x*2.7;
		float sway = .19 + .15*sin(gust) + .092*sin(phase);
		float length_down = UV.y*.344;
		VERTEX.z += length_down*sway;
		VERTEX.y += length_down*.5*sway*sway;
		NORMAL = normalize(vec3(-.25*UV.y*cos(phase),sway+.21*UV.y*cos(phase),1.));
	}
}

void fragment() {
	vec3 dye = COLOR.rgb;
	if (UV2.x > .5) {
		vec2 mark = (UV-vec2(.5,.425))*vec2(1.12,1.50)+.5;
		vec2 sample_at = clamp(mark,.002,.998);
		sample_at.x = (UV2.x-1.+sample_at.x)/6.;
		vec2 span = vec2(1.12/6.,1.50);
		vec4 stamp = textureGrad(cuts,sample_at,dFdx(UV)*span,dFdy(UV)*span);
		float print_ink = stamp.a*stamp.r;
		vec2 aa = max(fwidth(UV)*.48,vec2(.001));
		float hem = abs(UV.y-.091);
		float edge = abs(abs(UV.x-.5)-.446);
		float thread = max(1.-smoothstep(.018-aa.y,.022+aa.y,hem),1.-smoothstep(.006-aa.x,.012+aa.x,edge));
		if (solo.y > 0. && (solo.x >= 18. || abs(UV2.y-solo.x) < .5)) {
			EMISSION = vec3(1.,.52,.09)*solo.y*(.2+thread*.95+print_ink*.62);
		}
		float rib = sin(UV.x*16.+UV2.x*3.1+UV.y*1.3);
		dye = mix(dye,vec3(.98,.65,.24),thread*.9);
		dye = mix(dye,vec3(1.,.875,.59),print_ink*.98);
		dye *= .94+.09*rib+.025*sin(UV.y*153.)*(1.-smoothstep(.007,.025,aa.y));
	}
	ALBEDO = dye;
	ROUGHNESS = .87;
}
