shader_type spatial;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float glass = COLOR.a;
	ALBEDO = COLOR.rgb;
	METALLIC = 0.54*(1.-glass);
	ROUGHNESS = mix(.34,.21,glass);
	float facing = max(dot(NORMAL,VIEW),0.);
	float wick = 1. - smoothstep(.002,.064,abs(local.y-1.775));
	float ribs = .5+.5*cos(740.*local.x);
	ribs = mix(ribs,.5,smoothstep(.001,.006,fwidth(local.x)));
	EMISSION = (1.-glass)*COLOR.rgb*.12+glass*(COLOR.rgb*(.26+.46*facing+.23*ribs)+vec3(1.,.81,.48)*.34*wick*facing);
}
