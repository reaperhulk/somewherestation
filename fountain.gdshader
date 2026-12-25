shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
// Each fountain shares the stone mesh but carries its own freight mark.
instance uniform int pipe_mark = -1;
varying vec3 local_p;
varying flat float kind;
void vertex() {
	local_p = VERTEX;
	kind = UV2.x;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (kind < 0.5 || kind > 2.5) {
		vec2 plane = local_p.xz + local_p.y * vec2(0.66,0.84);
		vec3 grit = texture(stone,plane*1.9).rgb;
		ALBEDO = COLOR.rgb*(.56+.75*grit.r);
		ROUGHNESS = .78;
		if (kind > 2.5) {
			vec2 tile = abs(fract(UV*vec2(48.,1.))-.5);
			float d = tile.x+tile.y;
			ALBEDO = mix(ALBEDO,vec3(.91,.55,.17),1.-smoothstep(.29,.34,d));
			ALBEDO = mix(ALBEDO,vec3(.82,.69,.44),smoothstep(.435,.48,max(tile.x,tile.y)));
			if (pipe_mark>=0) {
				// Repeat Ramón’s stamp across every third tile.
				vec2 p = vec2(fract(UV.x*16.)-.5,UV.y-.5);
				p.x *= 3.;
				float aa = clamp(.6*fwidth(UV.x)*48.,.012,.18);
				float glaze = 1.-smoothstep(.42-aa,.42+aa,max(abs(p.x),abs(p.y)));
				float symbol;
				vec3 dye;
				if (pipe_mark==0) {
					float body = length((p-vec2(.069,0.))*vec2(.74,1.))-.194;
					float tail = max(abs(p.x+.241)-.116,abs(p.y)+.68*(p.x+.135)-.04);
					symbol = min(body,tail);
					dye = mix(vec3(.013,.14,.33),vec3(1.,.83,.38),1.-smoothstep(.03,.047+aa,length(p-vec2(.186,.055))));
				} else {
					float head = max(-p.x+.04,abs(p.y)+.85*p.x-.3);
					float stem = max(abs(p.y)-.063,abs(p.x+.114)-.21);
					symbol = min(head,stem);
					dye = vec3(.51,.048,.014);
				}
				vec3 stamp = mix(vec3(.98,.76,.39),dye,1.-smoothstep(-aa,aa,symbol));
				ALBEDO = mix(ALBEDO,stamp,glaze*(1.-smoothstep(.09,.18,aa)));
			}
			ROUGHNESS = .34;
		}
	} else {
		float foam;
		if (kind < 1.5) {
			float r = length(UV);
			vec2 p = local_p.xz;
			float broken = sin(29.*p.x+4.*TIME)*sin(44.*p.y-6.*TIME);
			float ripple = sin(86.*r-14.*TIME+broken+.53*sin(p.x*17.+TIME*2.));
			float weight = 1.-smoothstep(.015,.31,r);
			vec2 slope = (UV/max(.001,r))*ripple*.21*weight;
			slope += .081*sin(local_p.zx*31.+TIME*vec2(3.,4.));
			NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
			foam = (.094+.085*ripple)*weight+.72*(1.-smoothstep(.014,.089+.037*broken,r));
			foam += .047*broken+.035*ripple*weight;
		} else {
			foam = .39+.13*sin(56.*UV.x-34.*TIME+UV.y)+.08*cos(94.*UV.x-42.*TIME+UV.y);
		}
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		ALBEDO = mix(vec3(.018,.185,.172),vec3(.69,.93,.97),clamp(foam+.49*rim,0.,1.));
		ROUGHNESS = .21;
	}
}
