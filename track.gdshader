shader_type spatial;

uniform float spacing = 12.;
uniform sampler2D ballast : repeat_enable, filter_linear_mipmap;

// Gravel extends slightly beyond [0,1]. Only rail vertices use 2–5.
void vertex() {
	float band = floor((UV.x+0.5)*0.5);
	COLOR.r = band*0.5;
	UV.x -= 2.*band;
}

void fragment() {
	bool rail = COLOR.r > 0.25;
	// 96 repeats close the seam at tie 240. The iron samples
	// a narrow strip of the same map for fine pitting along its length.
	vec3 grit = texture(ballast, UV * (rail ? vec2(0.22,0.875) : vec2(1.8,0.4))).rgb;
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
		float edge = abs(UV.x-0.5);
		float steel = COLOR.r>0.75 ? 1.-smoothstep(0.29,0.5,edge) : 0.;
		vec3 oxide = mix(vec3(0.102,0.034,0.016),vec3(0.196,0.079,0.032),grit.r);
		float seam = smoothstep(0.,0.058+blur,joint);
		ALBEDO = mix(oxide,vec3(0.44,0.45,0.48),steel)*(0.31+0.69*seam);
		ROUGHNESS = 0.77-0.47*steel;
		METALLIC = 0.25+0.28*steel;
		if (COLOR.r<0.75) {
			// Recessed web, forged joint bar and two bolts on each side
			// of the gap. Both faces use the same mirrored coordinates.
			float width = fwidth(UV.x);
			float aa = clamp(width*0.5,0.01,0.18);
			ALBEDO *= 0.52+0.64*smoothstep(0.24-aa,0.36+aa,edge);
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
				METALLIC += 0.35*bar;
				ROUGHNESS -= 0.27*bolt*bar;
			}
		}
	}
}
