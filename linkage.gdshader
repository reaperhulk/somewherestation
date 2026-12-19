shader_type spatial;

// Six boxes per side, in the order used by motion.gd. Detail the broad
// faces in local space so both rods carry their fluting as they move.
varying flat int part;
varying vec3 local;

void vertex() {
	part = INSTANCE_ID % 6;
	local = VERTEX;
}

void fragment() {
	vec3 steel = vec3(0.51,0.48,0.44);
	vec3 brass = vec3(0.76,0.37,0.086);
	vec3 iron = vec3(0.072,0.052,0.039);
	vec3 paint = part<2 ? brass : steel;
	float aa = clamp(fwidth(local.y),0.015,0.49);
	if (abs(local.z)>0.499) {
		if (part==2 || part==3) {
			float edge = abs(local.y);
			float end = 1.-smoothstep(0.39,0.45,abs(local.x));
			float groove = 1.-smoothstep(0.11-aa,0.18+aa,edge);
			paint *= 0.76 + 0.54*smoothstep(0.28,0.45,edge) - groove*end*0.54;
		} else if (part!=5) {
			float r = length(local.xy);
			float ring = smoothstep(0.30-aa,0.33+aa,r);
			float nut = max(abs(local.x),dot(abs(local.xy),vec2(0.5,0.866)));
			paint = mix(iron,paint,ring);
			paint = mix(steel*1.25,paint,smoothstep(0.19-aa,0.24+aa,nut));
			paint *= 0.54 + 0.46*smoothstep(0.02,0.095+aa,r);
		}
	}
	float sky = (mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL))).y;
	float glint = pow(max(0.,1.-abs(sky-0.35)),8.);
	ALBEDO = paint*(0.62+0.76*glint);
	EMISSION = paint*(0.057+0.24*glint);
	METALLIC = 0.68;
	ROUGHNESS = 0.29;
}
