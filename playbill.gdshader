shader_type spatial;
uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform int play;
uniform vec2 admitted;
varying flat int kind;
varying vec3 local;
void vertex(){
	kind=int(round(COLOR.r*5.));
	// Collapse unearned ticket triangles without a fragment discard.
	if(kind>=4 && admitted[kind-4]<.5) VERTEX=vec3(0.);
	local=VERTEX;
}
void fragment(){
	vec3 base;
	ROUGHNESS=.76;
	if(kind<3){
		float grain=texture(wood,local.xy*vec2(5.,.65)).r;
		base=(kind==0 ? vec3(.16,.051,.016) : vec3(.012,.118,.091))*(.6+grain);
		if(kind==2){
			base=vec3(.91,.49,.145);
			METALLIC=.5;
			ROUGHNESS=.32;
		}
	}else{
		vec2 uv=(UV*.994+.003);
		if(kind==3) uv.x=(uv.x+float(play))*.25;
		else {
			uv=(uv+vec2(3.,float(kind-4)))*.25;
		}
		base=texture(paper,uv).rgb;
		// Falloff under the rim of the case.
		vec2 border=min(UV,1.-UV);
		base*=.76+.24*smoothstep(.0,.036,min(border.x,border.y));
	}
	ALBEDO=base;
	EMISSION=base*vec3(.24,.19,.13);
}
