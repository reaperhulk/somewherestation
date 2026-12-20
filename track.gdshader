shader_type spatial;

uniform sampler2D rolled : repeat_enable, filter_linear_mipmap;
instance uniform vec2 throw_step = vec2(0.);
uniform float spacing = 12.;
uniform sampler2D ballast : repeat_enable, filter_linear_mipmap;

// Gravel extends slightly beyond [0,1]. Only rail vertices use 2–5.
void vertex() {
	// Higher U bands encode the three moving cross sections.
	if (UV.x>8.) {
		float weight = floor(UV.x*.125);
		VERTEX.xz += throw_step*weight;
		UV.x -= 8.*weight;
	}
	float band = floor((UV.x+0.5)*0.5);
	COLOR.r = band*0.5;
	UV.x -= 2.*band;
}

void fragment() {
	bool rail = COLOR.r > 0.25;
	// One material sample per surface. Grain follows the wheel path.
	// Both repetitions close on the loop (60 lengths of steel, 96 gravel).
	vec4 stock = rail ? texture(rolled,UV.yx*vec2(.25,.19)) : texture(ballast,UV*vec2(1.8,.4));
	vec3 grit = stock.rgb;
	float blur = min(0.3, fwidth(UV.y));
	if (!rail) {
		float tie = abs(fract(UV.y + 0.5) - 0.5);
		float shade = mix(0.37, 1., smoothstep(0.16-blur, 0.49+blur, tie));
		shade = mix(shade, 1., smoothstep(0.44, 0.54, abs(UV.x-0.5)));
		float under = abs(abs(UV.x-0.5)-0.322);
		shade *= mix(0.54, 1., smoothstep(0.02, 0.1, under));
		vec2 slope = (grit.gb-0.5)*1.05;
		NORMAL = normalize(NORMAL + TANGENT*slope.x + BINORMAL*slope.y);
		vec3 stone = mix(vec3(0.138,0.091,0.073),vec3(0.352,0.284,0.225),grit.r);
		ALBEDO = stone*(0.29+0.86*grit.r*grit.r)*shade;
		ROUGHNESS = 0.96;
	} else {
		float joint = abs(fract((UV.y-0.5)/spacing+0.5)-0.5)*spacing;
		float u = UV.x-.5;
		float edge = abs(u);
		float width = fwidth(UV.x);
		float detail = 1.-smoothstep(.09,.35,width);
		vec3 oxide = mix(vec3(.079,.026,.014),vec3(.225,.085,.031),stock.a);
		oxide *= .72+.55*grit.r;
		float seam = smoothstep(0.,.045+blur,joint);
		ALBEDO = oxide*(.31+.69*seam);
		ROUGHNESS = .77;
		METALLIC = .25;
		if (COLOR.r>.75) {
			// A shallow crown rolls into two worn shoulders. Filter the
			// polished strip to its mean coverage before it gets subpixel.
			float steel = mix(.79,1.-smoothstep(.29,.48,edge+.058*(stock.a-.5)),detail);
			float roll = .23*u+sign(u)*.76*smoothstep(.29,.5,edge);
			NORMAL = normalize(NORMAL+TANGENT*detail*(roll+.16*(grit.b-.5)));
			float polish = (.68+.64*grit.r)*(.18+.82*seam);
			ALBEDO = mix(ALBEDO,vec3(.46,.485,.52)*polish,steel);
			ROUGHNESS -= (.41+.15*grit.r)*steel;
			METALLIC += .36*steel;
		} else {
			// Recessed web, forged joint bar and two bolts on each side
			// of the gap. Both faces use the same mirrored coordinates.
			float aa = clamp(width*0.5,0.01,0.18);
			float ledge = smoothstep(.24-aa,.38+aa,edge);
			ALBEDO *= .49+.73*ledge;
			float bevel = -sign(u)*ledge*(1.-ledge)*2.8;
			// The web shading continues between joints. Once either
			// smoothstep saturates the entire bar contribution is zero.
			if (joint<0.57+blur && width<0.65) {
				float fade = 1.-smoothstep(0.16,0.65,width);
				float bar = (1.-smoothstep(0.54-blur,0.57+blur,joint))*
					(1.-smoothstep(0.27-aa,0.29+aa,edge))*fade;
				float d = length(vec2((abs(joint-0.27)-0.145)*3.35,UV.x-0.5));
				float bolt = 1.-smoothstep(0.085-aa,0.119+aa,d);
				vec3 iron = oxide*0.59+0.035+0.11*smoothstep(0.19,0.27,edge);
				iron *= 0.48+0.52*smoothstep(0.10,0.19,d);
				ALBEDO = mix(ALBEDO,iron+bolt*vec3(0.21,0.17,0.13),bar);
				bevel = mix(bevel,sign(u)*smoothstep(.16,.27,edge)*.67+u*5.*bolt,bar);
				METALLIC += 0.35*bar;
				ROUGHNESS -= 0.27*bolt*bar;
			}
			NORMAL = normalize(NORMAL+TANGENT*detail*(bevel+.34*(grit.b-.5)));
		}
	}
}
