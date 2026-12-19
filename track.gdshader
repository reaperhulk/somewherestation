shader_type spatial;

uniform float spacing = 12.;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;

void fragment() {
	bool rail = COLOR.r > 0.25;
	float wear = texture(grit, UV * vec2(rail ? 0.08 : 1.25, 0.25)).r;
	float blur = min(0.3, fwidth(UV.y));
	if (!rail) {
		float tie = abs(fract(UV.y + 0.5) - 0.5);
		float shade = mix(0.4, 1., smoothstep(0.16-blur, 0.49+blur, tie));
		shade = mix(shade, 1., smoothstep(0.44, 0.54, abs(UV.x-0.5)));
		float under = abs(abs(UV.x-0.5)-0.322);
		shade *= mix(0.54, 1., smoothstep(0.02, 0.1, under));
		ALBEDO = vec3(0.26,0.19,0.143)*(0.12+1.16*wear*wear)*shade;
		ROUGHNESS = 0.98;
	} else {
		float joint = abs(fract((UV.y-0.5)/spacing+0.5)-0.5)*spacing;
		float steel = COLOR.r>0.75 ? 1.-smoothstep(0.29,0.5,abs(UV.x-0.5)) : 0.;
		vec3 oxide = mix(vec3(0.055,0.024,0.015),vec3(0.24,0.096,0.038),wear);
		ALBEDO = mix(oxide,vec3(0.44,0.45,0.48),steel)*(0.38+0.62*smoothstep(0.,0.075+blur,joint));
		ROUGHNESS = 0.77-0.47*steel;
		METALLIC = 0.25+0.28*steel;
	}
}
