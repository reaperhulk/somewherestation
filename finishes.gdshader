shader_type spatial;
// The repeated meshes are unit boxes and cylinders. Project grain in metres,
// keeping it fixed to each board even on rolling stock.
uniform sampler2D signs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec2 metres;
varying float material;
varying vec3 paint;
varying vec3 object_p;

void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*size;
	object_p = VERTEX;
	vec3 n = abs(NORMAL);
	metres = n.y>0.7 ? p.xz : n.x>0.7 ? p.zy : p.xy;
	material = INSTANCE_CUSTOM.x;
	// Only the front face carries lettering. The frame and back stay wood.
	if (material>9.5 && NORMAL.z<0.9) { material = 0.0; }
	if (material>8.5 && material<9.5) {
		float taper = 0.55 - VERTEX.y*0.9;
		VERTEX.xz *= taper;
		if (n.y<0.1) { NORMAL = normalize(NORMAL+vec3(0.,0.45,0.)); }
		material = 4.0;
	}
	if(material==1.0) {
		metres = UV*vec2(3.14159*size.x,size.y);
	} else if(size.y > max(size.x,size.z) && n.y<0.7) {
		metres = metres.yx;
	}
	metres += INSTANCE_CUSTOM.yz;
	paint = pow(COLOR.rgb,vec3(2.2));
}

void fragment(){
	bool stone = material>2.5 && material<3.5;
	bool roof = material>3.5 && material<4.5;
	bool gravel = material>4.5 && material<5.5;
	bool metal = material>1.5 && material<2.5;
	vec3 tex = (stone || roof || gravel) ? texture(rock,metres*(gravel ? 1.14 : 0.57)).rgb : texture(wood,metres*vec2(0.32,0.92)).rgb;
	float wear = tex.r;
	vec3 N = normalize(NORMAL);
	vec2 slope = (tex.gb-0.5)*(metal ? 0.12 : 0.49);
	NORMAL = normalize(N + TANGENT*slope.x + BINORMAL*slope.y);
	ALBEDO = paint * (stone ? 0.22+wear*1.05 : 0.18+wear*0.93);
	ROUGHNESS = 0.84;
	if (abs(material-1.0)<0.1) {
		float seam = abs(fract(metres.x*7.0)-0.5);
		ALBEDO *= (0.65 + 0.35*smoothstep(0.0,0.065,seam));
	}
	if (roof) {
		float rust = smoothstep(0.39,0.78,wear);
		vec3 aged = mix(vec3(0.085,0.073,0.063),paint*1.46,rust);
		float seam = abs(fract(metres.x*4.0)-0.5);
		ALBEDO = aged * (0.67+0.49*wear) * (0.84+0.16*smoothstep(0.,0.08,seam));
		METALLIC = 0.28;
		ROUGHNESS = 0.56;
	}
	if (gravel) {
		float shade = 0.42+0.58*smoothstep(0.,0.14,abs(object_p.z));
		ALBEDO = paint*(0.12+1.16*wear*wear)*shade;
	}
	if (material>9.5) {
		vec2 face = object_p.xy*vec2(1.0,-1.0)+0.5;
		face.y = (face.y+round(material)-10.0)*0.25;
		float lettering = texture(signs,face).r;
		vec3 enamel = vec3(1.0,0.81,0.49)*(0.81+0.33*wear);
		ALBEDO = mix(ALBEDO,enamel,lettering);
	} else if (material>6.5) {
		float radius = length(object_p.xz)*2.0;
		float aa = clamp(fwidth(radius),0.013,0.23);
		float rim = smoothstep(0.72-aa,0.72+aa,radius)-smoothstep(0.88-aa,0.88+aa,radius);
		float flange = smoothstep(0.91-aa,0.91+aa,radius);
		float hub = 1.-smoothstep(0.25-aa,0.25+aa,radius);
		vec3 center = material>7.5 ? vec3(0.028,0.018,0.018) : vec3(0.18,0.036,0.018);
		vec3 wheel = mix(center,vec3(0.52,0.061,0.016),rim);
		wheel = mix(wheel,vec3(0.8,0.42,0.12),hub);
		wheel = mix(wheel,vec3(0.19,0.17,0.16),flange);
		ALBEDO = wheel*(0.47+0.79*wear);
		ROUGHNESS = 0.47-flange*0.18;
		METALLIC = 0.37;
	} else if (material>5.5) {
		EMISSION = vec3(3.4,1.83,0.46);
	}
	if (metal) {
		vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float band = pow(max(0.0,1.0-abs(r.y-0.46)),6.0);
		float sheen = 0.13+band*0.68+0.13*max(0.,r.y);
		float grazing = pow(1.0-max(0.,dot(N,VIEW)),3.0);
		METALLIC = 0.63;
		ROUGHNESS = clamp(0.63-0.43*wear,0.2,0.54);
		// Tint the broad sky reflection with this face's paint and local light.
		ALBEDO = ALBEDO*1.35 + (0.16+paint)*(sheen+grazing*0.22);
		EMISSION = (vec3(0.098,0.099,0.107)+paint*0.2) * band * wear;
	}
}
