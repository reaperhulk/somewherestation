shader_type spatial;
render_mode cull_disabled;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float sag;
instance uniform float matches;
instance uniform float travel;

void vertex() {
	if (UV2.x>0.5) {
		float x = UV.x;
		float a = 9.0*x + 0.62*UV.y + UV2.y - TIME*3.2 - travel;
		float b = 15.0*x - 1.4*UV.y - TIME*4.8 - 2.0*travel;
		float fold = 0.044*sin(a)+0.012*sin(b);
		VERTEX.y -= x*(sag*(.78+.22*cos(a)));
		VERTEX.z += x*fold;
		float dz = fold+x*(0.396*cos(a)+0.18*cos(b));
		NORMAL = normalize(vec3(-dz,0.0,0.644));
	}
}
void fragment() {
	if (UV2.x<0.5) {
		ALBEDO = vec3(.88,.48,.115);
		METALLIC = .68;
		ROUGHNESS = .32;
	} else {
		vec2 p = vec2(UV.x,(UV2.x-1.+mix(.003,.997,UV.y))/3.);
		vec3 dye = texture(silk,p).rgb;
		float row = UV.y*10.-.5;
		float d = abs(UV.x-.068)*2.+abs(fract(row)-.5)*.1;
		float aa = max(fwidth(d),.002);
		float stitch = (1.-smoothstep(.032-aa,.032+aa,d))*step(0.,row)*step(row,matches);
		float nap = texture(grain,UV*vec2(.44,.22)).r;
		float weave = sin(UV.y*337.)*sin(UV.x*679.);
		float detail = 1.-smoothstep(.002,.006,fwidth(UV.x));
		float shade = .81+.29*nap+detail*.057*weave;
		ALBEDO = mix(dye,vec3(1.,.75,.29),stitch)*shade;
		EMISSION = ALBEDO*.09;
		ROUGHNESS = .77;
	}
}
