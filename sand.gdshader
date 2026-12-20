shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D grit_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D sediment : filter_linear_mipmap, repeat_enable;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 uv = p.xz + p.y * vec2(0.72, 0.58);
	float silt = texture(grain, uv * 0.041).r;
	vec3 grit = texture(grit_tex, uv * 0.29).rgb;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(grit.g-0.5, 0.0, grit.b-0.5) * 0.67);
	float sand_tone = 0.12 + silt * 0.44 + grit.r * 0.58;
	ALBEDO = COLOR.rgb * sand_tone;
	ROUGHNESS = 0.96;
	// Project across the cut rather than down onto it. Explicit
	// gradients keep the mips stable at the edge of the branch.
	vec2 wall = vec2(.48*p.z+.092*p.x,.89*p.y);
	vec2 dx = dFdx(wall);
	vec2 dy = dFdy(wall);
	if (p.y < -.1) {
		vec3 rock = textureGrad(sediment,wall+vec2(.04,.052)*(silt-.5),dx,dy).rgb;
		float bank = smoothstep(.1,.48,-p.y);
		vec3 ledge = vec3(.23*(rock.g-.5),rock.b-.5,rock.g-.5);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*ledge*bank*1.03);
		vec3 clay = mix(vec3(.57,.36,.21),vec3(.83,.65,.45),rock.r);
		ALBEDO = mix(ALBEDO,clay*COLOR.rgb*(.44+1.12*rock.r+.4*grit.r),bank);
		if (p.y < -1.08 && p.y >= -1.7) {
			float wet = 1.-smoothstep(-1.29,-1.14,p.y+.08*(silt-.5)+.03*(rock.r-.5));
			ALBEDO *= mix(vec3(1.),vec3(.37,.54,.58),wet);
			ROUGHNESS -= .56*wet;
		}
	}
}
