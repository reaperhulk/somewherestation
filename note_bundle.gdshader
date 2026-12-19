shader_type spatial;
uniform sampler2D covers : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float style;
varying vec3 p;
varying flat float layer;
varying flat float top;

void vertex(){
	p = VERTEX;
	layer = INSTANCE_CUSTOM.x;
	top = NORMAL.y;
}

void fragment(){
	bool tin = style==2.;
	vec3 brass = vec3(.77,.39,.094);
	vec3 ink = tin ? vec3(.009,.063,.09) : vec3(.23,.026,.012);
	ROUGHNESS = tin ? .33 : .76;
	METALLIC = tin ? .43 : 0.;
	if (layer==0.) {
		ALBEDO = vec3(.039,.013,.005);
	} else if (layer==3. && top>.9) {
		vec2 uv = (p.xz+.5)*vec2(.995,.992)+vec2(.0025,.004);
		vec3 face = texture(covers,vec2(uv.x,(uv.y+style)*.2)).rgb;
		ALBEDO = face;
		EMISSION = face*.09;
	} else if (tin) {
		ALBEDO = layer==2. ? ink : brass;
	} else {
		float leaves = .5+9.*p.y;
		float seam = mix(smoothstep(.045,.24,abs(fract(leaves)-.5)),.72,smoothstep(.24,.8,fwidth(leaves)));
		vec3 paper = vec3(.87,.61,.3)*(.64+.36*seam);
		ALBEDO = layer==2. ? paper : (style==0. ? ink : vec3(.68,.424,.18));
		float x = p.x+.5;
		if (style==3. && abs(abs(p.x)-.271)<.046) ALBEDO = vec3(.46,.038,.016);
		if (style==4. && abs(x-.311)<.047) ALBEDO = vec3(.017,.102,.24);
		if (style==1. && (abs(x-.74)<.013 || abs(p.z+.125)<.032)) ALBEDO = vec3(.31,.128,.038);
	}
}
