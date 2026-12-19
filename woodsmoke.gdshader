shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform float dusk;
varying flat float seed;
varying flat float strength;

void vertex() {
	vec3 mouth = MODEL_MATRIX[3].xyz;
	seed = fract(mouth.x*0.37 + mouth.z*0.13);
	float t = 1.0-UV.y;
	// A gust reaches each bend a little later than the one below.
	float gust = clock-3.1*t;
	float phase = seed*6.283;
	float drift = t*t*(1.12+0.28*sin(gust*1.3));
	vec3 center = mouth + vec3(drift,2.08*t,-0.29*drift);
	center.xz += t*vec2(sin(phase+gust*2.9),cos(phase+gust*3.4))*0.16;
	vec3 eye = INV_VIEW_MATRIX[3].xyz-mouth;
	float distance_to_eye = length(eye);
	vec3 across = normalize(vec3(eye.z,0.,-eye.x)+vec3(0.00001,0.,0.));
	center += across*VERTEX.x*(0.23+t*(1.18+0.23*sin(phase+gust*3.6)));
	strength = (1.-smoothstep(0.68,0.95,abs(eye.y)/max(0.001,distance_to_eye)))
		*(1.-smoothstep(30.,40.,distance_to_eye));
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(center,1.);
}

void fragment() {
	float t = 1.-UV.y;
	vec2 flow = vec2(UV.x*0.064+seed,0.24*t-clock*0.061);
	vec2 eddy = texture(grit,flow*0.63).gb-0.5;
	float ash = texture(grit,flow+eddy*0.046).r;
	float x = abs(UV.x-0.5+0.19*eddy.x);
	float veil = (1.-smoothstep(0.01,0.42,x))*smoothstep(0.,0.055,t)*(1.-smoothstep(0.12,1.,t));
	ALBEDO = mix(vec3(0.60,0.56,0.51),vec3(0.48,0.33,0.31),dusk)*(0.76+0.42*ash);
	ALPHA = strength*veil*(0.12+0.39*smoothstep(0.28,0.74,ash));
}
