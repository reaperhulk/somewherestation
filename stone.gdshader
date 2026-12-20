shader_type spatial;

// World coordinates keep the grain continuous across every face, even
// at the chipped corners. No UV seams or per-face tangent frames.
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 tex = texture(rock,(p.xz+p.y*vec2(.63,-.81))*1.84).rgb;
	vec2 slope = tex.gb-.5;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)*.9);
	float wet = 1.-smoothstep(-1.31,-1.19,p.y);
	ALBEDO = COLOR.rgb*(.18+1.29*tex.r)*(1.-.47*wet);
	ROUGHNESS = .84-.49*wet;
}
