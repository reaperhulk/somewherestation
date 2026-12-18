shader_type canvas_item;

void fragment() {
	vec3 photo = texture(TEXTURE, UV).rgb;
	float light = dot(photo,vec3(0.30,0.59,0.11));
	vec2 p = UV * 2.0 - 1.0;
	float fade = 1.0 - smoothstep(0.45,2.,dot(p,p))*0.44;
	vec3 paper = mix(vec3(0.115,0.066,0.046),vec3(1.,0.912,0.72),light*fade);
	COLOR = vec4(paper,1.);
}
