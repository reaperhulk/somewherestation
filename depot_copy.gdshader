shader_type spatial;

uniform sampler2D tooling : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tiles;
uniform vec3 cloth : source_color;
varying vec3 local;
varying flat float layer;

void vertex() {
	local = VERTEX;
	layer = INSTANCE_CUSTOM.x;
	if (layer==2. && NORMAL.y<0.9) layer = 1.;
}

void fragment() {
	vec3 gold = vec3(1.,.64,.21);
	vec3 base = cloth;
	float foil = 0.;
	ROUGHNESS = .78;
	if (layer==0.) {
		float leaf = 29.*local.y;
		float ruled = smoothstep(.03,.2,abs(fract(leaf)-.5));
		base = vec3(.93,.72,.44)*mix(.75+.25*ruled,.94,smoothstep(.16,.55,fwidth(leaf)));
	} else if (layer==2.) {
		vec2 p = (local.xz+.5)*vec2(768.,512.);
		foil = texture(tooling,local.xz+.5).r;
		base *= .48+.52*smoothstep(1.,6.,abs(p.x-42.));
		int i = int(clamp(floor((p.x-90.)/210.),0.,2.));
		vec2 panel = (p-vec2(195.+float(i)*210.,287.))/vec2(182.,114.);
		if (max(abs(panel.x),abs(panel.y))<.5) {
			vec2 uv = (vec2(tiles[i],float(i))+.5+panel*.975)/vec2(6.,3.);
			base = texture(marks,uv).rgb;
			ROUGHNESS = .47;
		}
	} else if (layer==3.) {
		foil = 1.-smoothstep(.006,.012,abs(abs(local.z)-.40));
	} else if (layer==4.) {
		base = vec3(.75,.34,.035);
	} else if (layer==5.) {
		base = vec3(.035,.012,.005);
	}
	ALBEDO = mix(base,gold,foil);
	EMISSION = foil*gold*.13;
	ROUGHNESS -= .38*foil;
	METALLIC = .4*foil;
}
