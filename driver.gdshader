shader_type spatial;
#include "res://polished_metal.gdshaderinc"

// Outward faces are local +Z on both sides of the engine. Keep the
// painted details in casting coordinates through each quarter turn.
varying vec2 wheel;
varying flat int finish;

void vertex() {
	wheel = VERTEX.xy;
	finish = 0;
	if (NORMAL.z>0.99 && VERTEX.z>0.075 && VERTEX.z<0.095) {
		finish = VERTEX.z>0.084 ? 2 : 1;
	}
}

void fragment() {
	vec3 metal = COLOR.rgb;
	vec2 pixel = fwidth(wheel);
	if (finish!=0) {
		float aa = max(0.0002,max(pixel.x,pixel.y)*0.5);
		float visible = 1.-smoothstep(0.003,0.013,aa);
		float r = length(wheel);
		vec3 gold = vec3(0.91,0.47,0.105);
		float line = abs(r-0.367);
		if (finish==2) {
			// A narrow inner border and three inset heads on the crescent.
			line = abs(r-0.259);
			vec2 p = vec2(wheel.x,abs(wheel.y));
			float stud = min(length(p+vec2(0.302,0.)),length(p-vec2(-0.21355,0.21355)));
			float socket = 1.-smoothstep(0.019-aa,0.021+aa,stud);
			float head = 1.-smoothstep(0.011-aa,0.014+aa,stud);
			metal = mix(metal,vec3(0.026,0.014,0.009),socket*visible);
			metal = mix(metal,vec3(0.53,0.43,0.32),head*visible);
		}
		float lining = 1.-smoothstep(0.003-aa,0.005+aa,line);
		metal = mix(metal,gold,lining*visible);
	}
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	polished_metal(metal,reflection.y,ALBEDO,EMISSION);
	METALLIC = 0.66;
	ROUGHNESS = 0.31;
}
