shader_type spatial;
// The repeated meshes are unit boxes and cylinders. Project grain in metres,
// keeping it fixed to each board even on rolling stock.
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
varying vec2 metres;
varying float material;
varying vec3 paint;

void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*size;
	vec3 n = abs(NORMAL);
	metres = n.y>0.7 ? p.xz : n.x>0.7 ? p.zy : p.xy;
	material = INSTANCE_CUSTOM.x;
	if(material==1.0) {
		metres = UV*vec2(3.14159*size.x,size.y);
	} else if(size.y > max(size.x,size.z) && n.y<0.7) {
		metres = metres.yx;
	}
	metres += INSTANCE_CUSTOM.yz;
	paint = pow(COLOR.rgb,vec3(2.2));
}

void fragment(){
	bool stone = material>2.5;
	bool metal = material>1.5 && !stone;
	vec3 tex = stone ? texture(rock,metres*0.57).rgb : texture(wood,metres*vec2(0.32,0.92)).rgb;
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
	if (metal) {
		vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float band = pow(max(0.0,1.0-abs(r.y-0.46)),6.0);
		float sheen = 0.10+band*0.41+0.13*max(0.,r.y);
		float grazing = pow(1.0-max(0.,dot(N,VIEW)),3.0);
		METALLIC = 0.63;
		ROUGHNESS = clamp(0.63-0.43*wear,0.2,0.54);
		// Tint the broad sky reflection with this face's paint and local light.
		ALBEDO = ALBEDO*1.35 + (0.16+paint)*(sheen+grazing*0.22);
		EMISSION = (vec3(0.047,0.053,0.064)+paint*0.2) * band * wear;
	}
}
