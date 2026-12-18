shader_type spatial;
uniform float dusk = 0.0;
varying vec2 pane;
varying vec2 extent;
varying float warmth;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pane = abs(NORMAL.x)>0.5 ? VERTEX.zy : VERTEX.xy;
	extent = abs(NORMAL.x)>0.5 ? s.zy : s.xy;
	warmth = fract(dot(INSTANCE_CUSTOM.yz,vec2(17.3,3.8)));
}
void fragment() {
	vec2 edge = (0.5-abs(pane))*extent;
	float aa = max(0.001,fwidth(edge.x)+fwidth(edge.y));
	float rim = min(edge.x,edge.y);
	float visible = smoothstep(0.011-aa*0.5,0.016+aa*0.5,rim);
	bool lantern = extent.y < 0.29;
	float crossbar = abs(pane.y-0.09)*extent.y;
	if (extent.y>0.45) {
		visible *= smoothstep(0.008-aa*0.35,0.016+aa*0.35,crossbar);
	}
	float glow = 1.0 - min(1.,length(pane*vec2(1.25,1.75)));
	float sky = clamp((mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y+0.45,0.,1.);
	float lamp = lantern ? 1.55 : 0.22+0.48*warmth;
	float light = visible*lamp*(0.38+1.4*glow);
	ALBEDO = mix(vec3(0.097,0.05,0.022),vec3(0.058,0.042,0.028)+sky*vec3(0.16,0.16,0.2),visible);
	EMISSION = vec3(1.,0.41+glow*0.13,0.094)*light*(lantern ? 1.2+dusk : 0.6+2.2*dusk);
	ROUGHNESS = 0.28;
}
