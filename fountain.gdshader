shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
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
