shader_type spatial;

instance uniform vec4 bell_pose = vec4(1.,0.,1.,0.);

instance uniform vec2 valve_pose = vec2(1.,0.);

instance uniform float pump_lift = 0.;

uniform sampler2D rolled : filter_linear_mipmap, repeat_enable;
uniform sampler2D badge : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 casting;
varying flat float finish;

void vertex() {
	casting = VERTEX;
	// The stationary number face sits between the bell and valve tags.
	finish = float(COLOR.a>=.75 && COLOR.a<.79);
	if (COLOR.a>.99 && COLOR.a<.999) {
		// Match the tangent of the curved crown between folded seams.
		finish = VERTEX.y>2.1 ? 3. : 2.;
		if (finish==2.) NORMAL = normalize(vec3(0.,1.,.62*VERTEX.z));
	} else if (COLOR.a<0.75) {
		vec2 turn = COLOR.a>0.25 ? bell_pose.xy : bell_pose.zw;
		mat2 rotation = mat2(turn,vec2(-turn.y,turn.x));
		vec2 pin = vec2(-0.81,1.839);
		VERTEX.xy = pin + rotation*(VERTEX.xy-pin);
		NORMAL.xy = rotation*NORMAL.xy;
	} else if (COLOR.a>=.79 && COLOR.a<.96 && (COLOR.a<.88 || VERTEX.x<.38)) {
		// Turn the lever and the near end of the cord. The cab end stays put.
		mat2 turn = mat2(valve_pose,vec2(-valve_pose.y,valve_pose.x));
		vec2 pivot = vec2(.145,2.102);
		VERTEX.xy = pivot + turn*(VERTEX.xy-pivot);
		NORMAL.xy = turn*NORMAL.xy;
	} else if (COLOR.a>.96 && COLOR.a<.99) {
		VERTEX.y += pump_lift;
	}
}

#include "res://polished_metal.gdshaderinc"

void fragment() {
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	if (finish==1.) {
		vec2 face = vec2(casting.z,1.19-casting.y)/.17+.5;
		vec3 paint = texture(badge,face).rgb;
		float gold = smoothstep(.05,.38,paint.g);
		polished_metal(paint,reflection.y,ALBEDO,EMISSION);
		EMISSION += paint*(.14+.36*gold);
		METALLIC = .14+.42*gold;
		ROUGHNESS = .39-.12*gold;
	} else if (finish>=2.) {
		vec2 p = casting.xz-vec2(1.,0.);
		vec2 q = abs(p);
		float aa = clamp(.55*max(fwidth(p.x),fwidth(p.y)),.0005,.035);
		float fine = 1.-smoothstep(.004,.016,aa);
		vec4 grain = texture(rolled,p*vec2(.95,1.65));
		float wear = smoothstep(.33,.89,grain.a);
		float edge;
		vec2 screw;
		float leaf = 0.;
		float red = 0.;
		if (finish>2.5) {
			// Clipped rule and compass rose on the rain cover.
			edge = min(.267-q.x,.192-q.y);
			float rule = max(.023-edge,(q.x+q.y-.384)*.707);
			float star = min(.31*max(q.x,q.y)+min(q.x,q.y)-.041,
				max(q.x,q.y)+.29*abs(q.x-q.y)-.064);
			leaf = 1.-smoothstep(-aa,aa,min(star,abs(rule)-.0028));
			red = 1.-smoothstep(-aa,aa,min(q.x+q.y-.026,abs(rule+.012)-.003));
			screw = q-vec2(.213,.138);
		} else {
			edge = min(min(.665-q.x,.625-q.y),abs(q.x-.409)-.012);
			edge = min(edge,max(q.x-.263,q.y-.188));
			screw = vec2(min(abs(q.x-.374),abs(q.x-.634)),p.y-.095*round(p.y/.095));
		}
		float head = (1.-smoothstep(.009-aa,.009+aa,length(screw)))*fine;
		float slot = 1.-smoothstep(.001-aa,.001+aa,abs(screw.x+.6*screw.y));
		vec3 tin = vec3(.061,.069,.083)*(.45+1.12*grain.r);
		tin = mix(tin,vec3(.113,.073,.051),wear*.57);
		tin *= .49+.51*smoothstep(.002,.052,edge);
		float gold = leaf*(1.-.56*wear);
		tin = mix(tin,vec3(.74,.39,.105),gold);
		tin = mix(tin,vec3(.39,.029,.018),red);
		tin = mix(tin,vec3(.43,.31,.183)*(1.-.89*slot-29.*screw.y),head);
		polished_metal(tin,reflection.y,ALBEDO,EMISSION);
		EMISSION += tin*(.08+.28*gold);
		METALLIC = .55;
		ROUGHNESS = .48+.16*wear-.19*gold-.12*head;
	} else {
		// Oblique projection in the rest pose keeps the brushing attached
		// to the bell, whistle lever and pump as they move.
		vec2 uv = casting.xy + casting.z*vec2(.71,-.61);
		vec4 grain = texture(rolled,uv*1.8);
		float gilded = smoothstep(.04,.45,COLOR.r-COLOR.b);
		float fine = 1.-smoothstep(.012,.045,length(fwidth(uv)));
		float tarnish = smoothstep(.41,.94,grain.a)*fine;
		vec3 metal = COLOR.rgb*(.69+.61*grain.r);
		metal *= 1.-tarnish*vec3(.32,.40,.48);
		polished_metal(metal,reflection.y,ALBEDO,EMISSION);
		float ground = smoothstep(.09,.54,-reflection.y);
		EMISSION += (metal+.06)*vec3(.21,.103,.042)*ground;
		METALLIC = .66-.21*tarnish;
		ROUGHNESS = clamp(.43-.13*gilded+.23*tarnish+.32*(.5-grain.r),.19,.61);
	}
}
