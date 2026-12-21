shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform int pattern;
uniform int cursor = -1;
uniform int picked = -1;
uniform vec2 suggestion = vec2(-1.);
uniform vec3 dye : source_color;

void vertex() {
	float phase = UV.x*31.41593;
	VERTEX.z += .005*sin(phase)*UV.y;
	VERTEX.y -= .012*sin(UV.x*3.14159)*UV.y;
	NORMAL = normalize(vec3(-.25*cos(phase)*UV.y,0.,1.));
}

void fragment() {
	vec2 grid = (UV-.04)*4./.92;
	vec2 q = abs(fract(grid)-.5);
	float aa = max(.002,fwidth(grid.x));
	float edge = max(q.x,q.y);
	int i = clamp(int(floor(grid.x))+4*int(floor(grid.y)),0,15);
	bool light = (pattern & (1<<i))!=0;
	vec3 cream = vec3(.97,.76,.43);
	vec3 cloth = light ? cream : dye;
	vec3 print_ink = light ? dye : cream;
	float star = min(edge*.94,max(q.x+q.y,abs(q.x-q.y))*.665);
	float ink = 1.-smoothstep(.228-aa,.228+aa,star);
	ink *= smoothstep(.122-aa,.122+aa,q.x+q.y);
	cloth = mix(cloth,print_ink,ink*.90);
	float corner = abs(q.x+q.y-.72);
	cloth = mix(cloth,print_ink,.55*(1.-smoothstep(.018,.018+aa,corner)));
	float dash = step(.35,fract(min(q.x,q.y)*16.));
	float seam = (1.-smoothstep(.004,.004+aa,abs(edge-.452)))*dash;
	cloth = mix(cloth,print_ink,seam*.73);
	cloth *= .59+.41*smoothstep(.0,.049,.5-edge);
	float hem = max(abs(UV.x-.5),abs(UV.y-.5));
	if (hem>.46) {
		cloth = dye*.63;
		if (abs(hem-.48)<.004) cloth = cream;
	} else {
		bool show_hint = float(i)==suggestion.x || float(i)==suggestion.y;
		if (i==picked || i==cursor || show_hint) {
			vec3 thread = i==picked ? vec3(.13,1.,.83) : vec3(1.,.62,.06);
			if (edge>.38) cloth = vec3(.016,.014,.035);
			if ((edge>.414 && edge<.476) || (i==picked && edge<.082)) {
				cloth = thread;
				EMISSION = thread*.6;
			}
		}
	}
	float weave = texture(grain,UV*vec2(.6,5.)).r+texture(grain,UV*vec2(6.,.5)).r;
	ALBEDO = cloth*(.85+.15*weave);
	ROUGHNESS = .94;
}
