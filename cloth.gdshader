shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cotton : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float pattern;

// The top edge is pinned. Each hem catches the breeze at a different time.
void vertex() {
	float phase = TIME*1.72 + pattern*2.36 + UV.x*5.4;
	float weight = UV.y*UV.y;
	float sway = sin(phase)*0.028+sin(phase*2.0+UV.y*3.0)*0.006;
	VERTEX.z += weight*sway;
	NORMAL = normalize(NORMAL+vec3(-0.16*weight*cos(phase),2.0*UV.y*sway,0.));
}

void fragment() {
	vec2 sample_uv = (UV*0.994+0.003+vec2(0.,pattern))*vec2(1.,1./3.);
	vec3 dye = texture(cotton,sample_uv).rgb;
	// Shallow channels where the batting is stitched down.
	vec2 grid = abs(fract((UV-0.055)*3.368)-0.5);
	float seam = smoothstep(0.447,0.5,max(grid.x,grid.y));
	ALBEDO = dye*(0.98-0.28*seam);
	ROUGHNESS = 0.96;
	BACKLIGHT = dye*0.16;
}
