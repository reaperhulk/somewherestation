shader_type spatial;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 leaf;
varying vec3 local;
varying vec3 face;

void vertex() {
	local = VERTEX;
	face = abs(NORMAL);
	if (UV.x>1.5) {
		vec3 p = VERTEX-vec3(.535,.613,.222);
		// The right page underneath changes as the sheet lifts. Both
		// sides of the turning leaf share a hinge and a gentle curl.
		float t = p.x/.2;
		float lift = .014*abs(t)*(1.-abs(t));
		VERTEX.y += lift;
		NORMAL = normalize(vec3(.07*(2.*t-sign(t)),1.,0.));
		if (UV.x>2.5) {
			if (leaf.z==0.) {
				VERTEX.x = .535;
				VERTEX.y = .613;
			} else {
				float angle = PI*leaf.z-.29*t*sin(PI*leaf.z);
				float slope = angle-.29*t*sin(PI*leaf.z);
				VERTEX.x = .535+p.x*cos(angle);
				VERTEX.y += .001+p.x*sin(angle);
				NORMAL = vec3(-sin(slope),cos(slope),0.)*(UV.x>3.5 ? -1. : 1.);
			}
		}
		local = p;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .58;
	if (UV.x>1.5) {
		bool back = UV.x>3.5;
		float page = (back || (UV.x<2.5 && local.x>0. && leaf.z>0.)) ? leaf.y : leaf.x;
		vec2 st = vec2(.5+(back ? -local.x : local.x)/.4,.5+local.z/.24);
		st.y = (page+clamp(st.y,.005,.995))/3.;
		vec3 ink = texture(paper,st).rgb;
		float crease = smoothstep(0.,.024,abs(local.x));
		float fibre = texture(wood,local.xz*4.).r;
		ALBEDO = ink*(.54+.42*crease)*(.82+.31*fibre);
		ROUGHNESS = .87;
	} else if (UV.y>.5) {
		vec2 along = face.y>.5 ? local.xz : vec2(local.y,local.x+local.z);
		float grain = texture(wood,along*vec2(1.1,2.3)).r;
		ALBEDO *= .42+.94*grain;
		ROUGHNESS = .69;
	} else if (UV.x>.5) {
		// Wrap the check continuously from the table top over either edge.
		vec2 p = vec2(local.x,local.z+sign(local.z)*(.589-local.y));
		vec2 threads = p*13.;
		vec2 coverage = clamp(.5-abs(fract(threads)-.5),0.,.5);
		vec2 width = max(vec2(.001),fwidth(threads));
		vec2 dye = mix(smoothstep(.25-width*.5,.25+width*.5,coverage),vec2(.5),smoothstep(.4,1.,width));
		vec3 red = vec3(.54,.036,.013);
		ALBEDO = mix(ALBEDO,red,(dye.x+dye.y)*.5);
		ROUGHNESS = .91;
	}
}
