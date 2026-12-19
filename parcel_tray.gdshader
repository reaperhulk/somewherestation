shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D lettering : filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float sender;
varying flat float kind;
varying vec3 p;
varying flat vec3 face;

void vertex(){
	p = VERTEX;
	face = abs(NORMAL);
	kind = INSTANCE_CUSTOM.x;
	sender = INSTANCE_CUSTOM.y;
}

void fragment(){
	vec2 uv = face.y>.9 ? p.xz : (face.z>.9 ? p.xy : p.zy);
	vec2 aa = clamp(fwidth(uv),vec2(.003),vec2(.2));
	float edge = max(abs(uv.x),abs(uv.y));
	vec3 brass = vec3(.86,.51,.129);
	vec3 ink = COLOR.rgb;
	ROUGHNESS = .76;
	if(kind==0.){
		ink *= .59+.83*texture(grain,uv*vec2(1.,.21)).r;
	} else if(kind==2. && face.y>.9){
		float fold = abs(p.z+.93*abs(p.x)-.055);
		float seam = 1.-smoothstep(.008,.018+aa.y,fold);
		ink *= 1.-.59*seam-.12*step(.055,p.z+.93*abs(p.x));
	} else if(kind==3.){
		float cord = face.y>.9 ? min(abs(uv.x),abs(uv.y)*.57) : abs(uv.x);
		float string = 1.-smoothstep(.009,.015+aa.x,cord);
		ink = mix(ink*(1.-.19*smoothstep(.45,.50,edge)),vec3(.97,.74,.36),string);
	} else if(kind==4. && face.y>.9){
		vec2 page = vec2(uv.x+.5,(288.+(uv.y+.5)*224.)/512.);
		ink = mix(ink,brass,texture(lettering,page).r);
	} else if(kind==5. && face.y>.9){
		vec2 tile = vec2(mod(sender,2.),floor(sender*.5));
		ink *= 1.-.97*texture(lettering,(tile+uv+.5)*vec2(.5,.1875)).r;
	} else if(kind==6.){
		if(length(uv)>.5) discard;
		ink *= .72+.6*smoothstep(.26,.4,length(uv));
		ROUGHNESS = .39;
	}
	ALBEDO = ink;
	EMISSION = ink*.13;
}
