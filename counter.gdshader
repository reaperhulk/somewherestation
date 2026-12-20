shader_type spatial;
uniform sampler2D pass_form : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D forms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 towns;
uniform float press;
uniform vec2 music;
uniform bool reverse_face;
uniform int stamps;
uniform float dusk;
uniform sampler2D leather : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex(){
	at=VERTEX;
	if(COLOR.b>.9) VERTEX.y-=press;
	if(reverse_face && COLOR.b>.1 && COLOR.b<.26){
		// Each cutout carries a constant cell number on all its triangles.
		int cell=int(round(COLOR.g*10.))-1;
		int service=cell+2-2*(cell%3);
		COLOR.r=cell>=0 && (stamps & (1<<service))!=0 ? 1. : 0.;
	}
}
void fragment(){
	vec3 ink;
	float halo=0.;
	ROUGHNESS=.72;
	if(COLOR.a<.5){
		vec2 p=abs(at.xz);
		vec2 border=vec2(.5225,.098)-p;
		float edge=min(border.x,border.y);
		float grain=texture(leather,at.xz*3.).r;
		ink=vec3(.013,.064,.052)*(.55+grain);
		float rule=min(abs(edge-.006),abs(edge-.011));
		float aa=max(.0003,fwidth(rule));
		float foil=1.-smoothstep(.0005,.0009+aa,rule);
		float stud=length(p-vec2(.493,.067));
		foil=max(foil,1.-smoothstep(.006,.007,stud));
		ink=mix(ink,vec3(.78,.39,.077),foil);
		METALLIC=.42*foil;
		// Short contact shadows. Fold both stacks onto the same footprint.
		vec2 d=vec2(p.x-.276,at.z);
		d.y-=.052*d.x;
		float gap=length(max(abs(d)-vec2(.144,.072),vec2(0.)));
		ink*=.31+.69*smoothstep(0.,.015,min(gap,length(p)-.088));
	}else if(COLOR.b<.1){
		vec2 pos=(vec2(mix(towns.x,towns.y,COLOR.r),COLOR.r)+.006+.988*UV)/vec2(4.,2.);
		ink=texture(forms,pos).rgb;
		if(COLOR.g<.5) ink=vec3(.56,.34,.17)*(.8+.18*cos(42.*UV.y));
	}else if(COLOR.b<.26){
		vec2 edge=min(UV,1.-UV)*vec2(600.,800.);
		float grain=texture(leather,UV*1.6).r;
		vec2 print_uv=reverse_face ? vec2((UV.x+COLOR.r)*.5,UV.y) : UV;
		ink=texture(pass_form,print_uv).rgb*(.89+.23*grain);
		ink*=.56+.44*smoothstep(0.,7.,min(edge.x,edge.y));
		// Light only the earned punches on this face, including the coda.
		if (music.y>0. && COLOR.r>.5) {
			vec2 grid=UV*vec2(600.,800.)-vec2(140.,292.);
			vec2 cell=round(grid/vec2(160.,150.));
			float slot=(reverse_face ? 2.-cell.x : cell.x)+3.*cell.y;
			if (music.x==slot || music.x==9.) {
				float d=length(grid-cell*vec2(160.,150.));
				halo=music.y*(1.-smoothstep(31.,68.,d)+1.6*(1.-smoothstep(1.,5.,abs(d-46.))));
			}
		}
	}else if(COLOR.b<.5){
		ink=vec3(.11,.038,.016)*(.85+.14*sin(UV.y*2400.));
	}else{
		// The dark window and the bright sky meet on the curved brass.
		float skyline=dot(reflect(-VIEW,NORMAL),VIEW_MATRIX[1].xyz);
		ink=vec3(.96,.49,.095)*(.31+.67*smoothstep(-.32,.26,skyline));
		ink*=1.-.52*smoothstep(.75,.96,cos((UV.y-.034)*780.))*step(.029,UV.y)*step(UV.y,.039);
		METALLIC=.56;
		ROUGHNESS=.27;
	}
	// Light from the office lamp falls away toward the platform.
	vec3 wick=at-vec3(.105,.22,-.176);
	float light=dusk*.058/(.045+dot(wick,wick));
	EMISSION=ink*light*vec3(1.,.55,.21)+halo*vec3(2.2,.85,.13);
	ALBEDO=ink;
}
