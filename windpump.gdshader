shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform vec4 stroke;
uniform vec2 lengths;
varying vec2 surface_p;
varying float radius;

void vertex() {
	radius = length(VERTEX.xy);
	surface_p = vec2(VERTEX.x - VERTEX.z*0.48, VERTEX.y);
	if (UV.x > 0.5 && UV.x < 1.5) {
		mat2 turn = mat2(stroke.xy,vec2(-stroke.y,stroke.x));
		VERTEX.xy = turn*VERTEX.xy;
		NORMAL.xy = turn*NORMAL.xy;
	} else if (UV.x > 2.5) {
		// Rotate a rigid link about the slider to meet the crank pin.
		vec2 axis = vec2(stroke.z,lengths.x*stroke.y-stroke.w)/lengths.y;
		mat2 tilt = mat2(vec2(axis.y,-axis.x),axis);
		VERTEX.xy = tilt*(VERTEX.xy+vec2(0.,lengths.y))+vec2(0.,stroke.w);
		NORMAL.xy = tilt*NORMAL.xy;
	} else if (UV.x > 1.5) {
		VERTEX.y += stroke.w+lengths.y;
	}
}

void fragment() {
	float grain = texture(grit,surface_p*0.84).r;
	vec3 paint = COLOR.rgb;
	if (UV.x>0.5 && UV.x<1.5 && COLOR.b>0.22) {
		float r = radius;
		float edge = max(0.003,fwidth(r));
		float stripe = 1.-smoothstep(0.038-edge,0.038+edge,abs(r-1.045));
		paint = mix(paint,vec3(0.38,0.041,0.018),stripe);
	}
	ALBEDO = paint*(0.61+grain*0.68);
	ROUGHNESS = 0.68-0.29*grain;
	METALLIC = 0.33;
}
