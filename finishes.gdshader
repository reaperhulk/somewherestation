shader_type spatial;
// The repeated meshes are unit boxes and cylinders. Project grain in metres,
// keeping it fixed to each board even on rolling stock.
uniform sampler2D signs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D rolled : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
uniform sampler2D dial : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D travelers : source_color, filter_linear_mipmap, repeat_disable;
uniform float dusk;
uniform bool occupied;
uniform int blends;
uniform vec4 profiles = vec4(0.,1.,2.,3.);
// Only the boardwalk material receives these. xy is the axle midpoint
// in world xz, zw the unit vector across the deck.
uniform vec4 cart_a;
uniform vec4 cart_b;
uniform vec4 cart_c;
uniform vec3 contact_weight;
uniform bool platform_cutaway;
uniform vec3 garden_contact = vec3(0.);

varying vec2 metres;
varying float material;
varying vec3 object_p;

void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*size;
	object_p = VERTEX;
	vec3 n = abs(NORMAL);
	metres = n.y>0.7 ? p.xz : n.x>0.7 ? p.zy : p.xy;
	material = INSTANCE_CUSTOM.x;
	// Timber, hardware and roofing skip the specialized profile tests.
	if (material<9.5) {
		if (material==4. && abs(INSTANCE_CUSTOM.w)>1. && NORMAL.y>0.9) {
			// Sheet index across the slope, then distance from the drip edge.
			object_p = vec3((VERTEX.x+0.5)*abs(INSTANCE_CUSTOM.w),
				size.z*0.5-p.z*sign(INSTANCE_CUSTOM.w),size.z+2.);
		} else if (material==4. && abs(INSTANCE_CUSTOM.w)==12.) {
			// The shop sheets cover timber. Show the painted rake boards
			// and soffit along the exposed edges of the same roof box.
			material = 0.;
			COLOR.rgb = vec3(0.054,0.102,0.073);
		} else if (material==6.0) {
			if (NORMAL.y<0.9) { material = 2.0; }
			else { object_p.y = size.y; }
		} else if (material==7.) {
			// Both wheel faces use the same radial frame, independent of cap UVs.
			object_p.y = n.y;
			if (n.y>0.9) {
				TANGENT = vec3(1.,0.,0.);
				BINORMAL = vec3(0.,0.,1.);
			}
		} else if (material==8.) {
			// Old heartwood and silvered boards share the timber sample.
			// Use the original tie centre so widening turnouts keeps the stain.
			float age = fract(dot(INSTANCE_CUSTOM.yz,vec2(1.713,2.359)));
			COLOR.rgb = mix(COLOR.rgb*vec3(.68,.74,.8),vec3(.196,.124,.082),age*age);
			if (NORMAL.y<0.9) {
				material = 0.;
				COLOR.rgb *= .64+.36*(VERTEX.y+.5);
				if (n.x>.9) {
					metres *= vec2(4.1,1.8);
					COLOR.rgb *= vec3(1.3,1.19,1.1);
				}
			}
			else {
				// Long turnout timbers carry two pairs of rail seats.
				object_p = vec3(p.x,max(0.,(size.x-1.15)*0.5),p.z);
			}
		} else if (material==9.) {
			float taper = 0.55 - VERTEX.y*0.9;
			VERTEX.xz *= taper;
			if (n.y<0.1) { NORMAL = normalize(NORMAL+vec3(0.,0.45,0.)); }
			material = 4.0;
		}
	} else if (material>=90.) {
		// Turn each piece in its own frame so the grain follows a waving arm.
		float taper = .10;
		if (material==91.) taper = .29;
		if (material==92.) taper = .19;
		if (material==93. || material==94.) taper = -.55;
		if (material==95.) {
			taper = -.06;
			VERTEX.y += .62*VERTEX.x*VERTEX.x-.16*VERTEX.z;
		}
		if (material==96.) taper = -.24;
		if (material==97.) {
			// Keep the sole at its measured size for the boarding step solve.
			VERTEX.x *= 1.-.21*(VERTEX.y+.5);
			VERTEX.z *= 1.-.28*(VERTEX.y+.5);
		} else {
			VERTEX.xz *= 1.+VERTEX.y*taper;
			if (n.y<.1) NORMAL = normalize(NORMAL-vec3(0.,.5*taper,0.));
		}
		metres = n.y>.7 ? p.xz*3. : vec2(p.y*1.4,UV.x*3.);
	} else if (material==22.0) {
		material = -1.0;
		// The free jet draws in below the nozzle. Keep its centerline
		// fixed so the narrow end always reaches the filler.
		float fall = 0.5-VERTEX.y;
		VERTEX.xz *= inversesqrt(1.+fall*size.y*1.6);
		metres = vec2(UV.x,fall*size.y);
	} else if (material==20.0 || material==21.0) {
		// Profile the skirt and jacket in the existing cylinder batch.
		float taper = material==20.0 ? -0.55 : 0.13;
		VERTEX.xz *= 1.0 + VERTEX.y*taper;
		if (n.y<0.1) { NORMAL = normalize(NORMAL-vec3(0.,0.5*taper,0.)); }
		material = 0.0;
	} else if (material==57. || material==58.) {
		// Offset the lower ring only. The trim sits 15% up the same
		// tapered panel, so its corners follow the same generators.
		bool band = material==58.;
		float down = band ? .85-.05*VERTEX.y : .5-VERTEX.y;
		float rise = INSTANCE_CUSTOM.y + .4335*VERTEX.z*INSTANCE_CUSTOM.z + .49725*VERTEX.x*INSTANCE_CUSTOM.w;
		if (!band) {
			VERTEX.xz *= 1.-.55*VERTEX.y;
			if (n.y<.1) NORMAL = normalize(NORMAL+vec3(0.,.275,0.));
		}
		VERTEX.y += rise*down/(band ? .022 : .44);
		material = 0.;
	} else if (material==61. || material==62.) {
		// Mirror the two leaves. Positive X runs toward the jamb.
		bool strap = material==62.;
		material = NORMAL.z<-.9 ? (strap ? -24. : -23.) : (strap ? 2. : 0.);
		object_p = vec3(p.x*INSTANCE_CUSTOM.w,p.y,INSTANCE_CUSTOM.w);
	} else if (material==60.) {
		// The bezel turns a quarter turn about X. Local +Z runs down.
		material = NORMAL.y>.9 ? -22. : 2.;
		// Apply the depot clock's enamel proportions to every bezel.
		object_p.xy = VERTEX.xz*(.426/.389)+.5;
	} else if (material==59.) {
		// Lay the lining out in metres on vertical faces. Turn the fascia
		// and center the shaft pattern between its two wooden collars.
		bool fascia = size.x>1.;
		material = (fascia || size.x<.08 ? n.z : 1.-n.y)>.9 ? -21. : 0.;
		object_p = fascia ? vec3(p.y,p.x,0.) : vec3(metres.x,p.y-(size.y>1. ? .1875 : 0.),size.x);
	} else if (material==56.) {
		// The counter faces west. Its two returns face north and south.
		bool front = size.x<0.1;
		material = (front ? NORMAL.x< -0.9 : NORMAL.z*INSTANCE_CUSTOM.w>0.9) ? -20. : 0.;
		object_p = vec3(front ? p.zy : p.xy,(front ? size.z : size.x)*0.5);
	} else if (material==67.) {
		// Chisel each red survey point from the existing end cap.
		VERTEX.xy *= .54+.92*VERTEX.z;
		if (n.z<.5) NORMAL = normalize(vec3(NORMAL.xy,-.46));
		material = 0.;
	} else if (material==66.) {
		// One stack of galvanized roofing, fixed in cart coordinates.
		material = n.y>.9 ? -31. : -30.;
		object_p = vec3(VERTEX.xy,n.z);
		metres *= vec2(2.2,1.8);
	} else if (material==65.) {
		// Local transverse/longitudinal coordinates for the cab joinery.
		bool rail = INSTANCE_CUSTOM.w==2.;
		bool corner = INSTANCE_CUSTOM.w==3.;
		bool front = n.z>.9 && (corner || NORMAL.z*INSTANCE_CUSTOM.z>0.);
		material = front ? (rail ? -29. : -28.) : (rail ? 2. : 0.);
		object_p = rail ? vec3(p.y,p.x,size.y*.5) : vec3(p.x,p.y,size.x*.5);
		if (!rail && n.y<.9) metres = vec2(p.y+INSTANCE_CUSTOM.y,metres.x);
	} else if (material==64.) {
		// Continuous grain up each pilot slat. Offset it by the board's
		// place in the fan, leaving the lining fixed to the front.
		material = n.y>.9 ? 0. : -27.;
		object_p = vec3(metres.x,.5*size.y+p.y,NORMAL.x<-.9 ? size.x : 0.);
		metres = metres.yx*vec2(.72,2.1)+INSTANCE_CUSTOM.zy;
	} else if (material==55.) {
		// Only the forward face carries the pilot beam or link pocket.
		material = NORMAL.x< -0.9 ? -19. : (size.z<0.2 ? 2. : 0.);
		object_p = vec3(p.zy,size.z);
	} else if (material==54.) {
		// Taper each limb toward its fork and run the bark up the stem.
		VERTEX.xz *= 1.-0.62*VERTEX.y;
		metres.y *= 3.6;
		material = 0.;
	} else if (material==53.) {
		material = NORMAL.y>0.9 ? -18. : 2.;
		object_p.xy = vec2(VERTEX.x,-VERTEX.z)*2.;
	} else if (material==52.) {
		material = -17.;
		object_p.y = p.y+size.y*0.5;
	} else if (material==51.) {
		material = NORMAL.z>0.9 ? -16. : 2.;
		object_p.xy = p.xy;
	} else if (material==50.) {
		material = -15.;
		// Keep the face coordinates in metres. A signed half-width
		// distinguishes the end grain from the strapped faces.
		vec2 half_size = (n.y>0.7 ? size.xz : n.x>0.7 ? size.zy : size.xy)*0.5;
		object_p = vec3(half_size.x*(n.x>0.7 ? -1. : 1.),half_size.y,n.y);
		metres -= INSTANCE_CUSTOM.yz;
	} else if (material==49.) {
		// Wrap the steam chest lid around both ends, keeping the same
		// inset on the narrower ends as on the long sides.
		material = n.y>0.9 ? 2. : -14.;
		// Reverse the lettering on the opposite bank. End panels
		// have their own symmetric compass ornament.
		object_p = vec3(metres.x*(n.z>.9 ? NORMAL.z : 1.),metres.y,n.z>.9 ? size.x*.5 : -size.z*.5);
	} else if (material==48.) {
		if (INSTANCE_CUSTOM.w==2.) {
			// Packed box normals can decode with a small Z component on
			// the rim. Only the outward broad face carries the enamel.
			material = n.z>.9 && NORMAL.z*INSTANCE_CUSTOM.z>0. ? -13.25 : 2.;
			object_p.xy = vec2(.5+VERTEX.x*NORMAL.z,.5-VERTEX.y);
		} else {
			material = n.z>0.9 ? -13. : 0.;
			object_p.xy = p.xy;
		}
	} else if (material==47.) {
		// The boiler axis points toward the pilot. X runs aft, Y is
		// height above the bore, Z wraps once around the jacket.
		material = n.y<0.1 ? -12. : 2.;
		object_p = vec3(INSTANCE_CUSTOM.y-p.y,p.x,UV.x);
		metres = vec2(-p.y,UV.x*2.7);
	} else if (material==46.) {
		// Read the same numeral from either side of the headlamp.
		material = n.z>0.9 ? -11. : 2.;
		object_p.x *= sign(NORMAL.z);
	} else if (material==45.) {
		// Close both gables with one tapered box. Continue the
		// clapboard courses around the ends and along the back wall.
		if (INSTANCE_CUSTOM.w==0.) { VERTEX.z *= 0.5-VERTEX.y; }
		material = n.x>0.9 || NORMAL.z< -0.9 || (INSTANCE_CUSTOM.w<0. && n.z>0.9) ? 26. : 0.;
	} else if (material==44.) {
		// Glaze the long sides alone. Ten lights under each eave.
		material = n.z>0.9 ? -10. : 0.;
		object_p.xy = vec2((VERTEX.x+0.5)*10.,VERTEX.y);
	} else if (material==43.) {
		// Only the fair detail batch binds the row of nine ceramic designs.
		int id = int(INSTANCE_CUSTOM.w);
		bool earned = (blends & (1<<id))!=0;
		material = NORMAL.z>0.9 ? (earned ? -8. : -9.) : 0.;
		object_p.xy = vec2((float(id)+0.5+VERTEX.x*0.974)/9.,0.5-VERTEX.y*0.974);
	} else if (material==63.) {
		// Wear follows the brass runners through the open freight door.
		material = NORMAL.y>.9 ? -25. : 2.;
		object_p.xy = p.xz;
		metres = p.zx;
	} else if (material==42.) {
		// The sliding leaf uses its own local origin and carries no lettering.
		float side = INSTANCE_CUSTOM.w;
		material = NORMAL.z*(side==0. ? -1. : side)>0.9 ? -7. : 0.;
		object_p = vec3(p.x+INSTANCE_CUSTOM.y,p.y+1.34,side);
		if (side>0. && NORMAL.z<-.9) {
			material = -26.;
			object_p.z = p.x;
		}
		metres = metres.yx;
	} else if (material==41.) {
		// The freight batch binds the label sheet to the sign sampler.
		material = NORMAL.z< -0.9 ? -6. : 0.;
		object_p.xy = (vec2(INSTANCE_CUSTOM.w*256.+14.,17.)+(0.5-VERTEX.xy)*vec2(228.,39.))/vec2(textureSize(signs,0));
	} else if (material==40.) {
		// Fixed coach sides have different origins around the sliding door.
		float side = INSTANCE_CUSTOM.w;
		material = NORMAL.z*side>0.9 ? -5. : 0.;
		object_p = vec3(p.x+INSTANCE_CUSTOM.y,p.y+1.34,side);
	} else if (material==39.) {
		material = NORMAL.z>0.9 ? -4. : 0.;
	} else if (material==38.) {
		// The iron fastenings face the track.
		material = NORMAL.z>0.9 ? 5. : 0.;
	} else if (material==37.) {
		// One stripe coordinate across both the canopy and its front drop.
		object_p.x = (VERTEX.x+0.5)*INSTANCE_CUSTOM.w;
		object_p.z = size.y>size.z && n.z>0.9 ? VERTEX.y+0.5 : 2.;
		material = -3.;
	} else if (material==36.) {
		// Four half bricks across each face. Start each course at a corner.
		object_p.xy = vec2((n.x>0.7 ? VERTEX.z : VERTEX.x)+0.5,VERTEX.y+0.5)*vec2(2.,14.);
		material = -2.;
	} else if (material==34.) {
		// Both cylinder covers share a radial layout. Keep their tag
		// separate from the jacket even at the common rim.
		if (n.y>0.9) {
			material = 35.;
			metres = p.xz*3.;
		} else {
			// Continuous across the drum seam, two turns of mill grain.
			metres = vec2(UV.x*2.,p.y*1.75);
		}
	} else if (material>=32.) {
		// The two half drums share the widest ring and its radial normals.
		float h = VERTEX.y + material - 32.5;
		VERTEX.xz *= 1. - abs(h)*0.161;
		if (n.y<0.1) {
			NORMAL = normalize(NORMAL + vec3(0.,h*0.161,0.));
			object_p.xy = vec2(UV.x*16.,h);
			metres = vec2(h*size.y,UV.x*3.14159*size.x);
			material = 32.;
		} else {
			object_p.y = INSTANCE_CUSTOM.w;
			material = 33.;
		}
	} else if (material>28.5) {
		// Flatten the palm along the wrist and round the fingertips.
		if (material==31.0) {
			if (INSTANCE_CUSTOM.w==5.) {
				// Lift the centre of the cap and blend its rim into the sides.
				if (VERTEX.y>0.) {
					float radius = length(VERTEX.xz);
					NORMAL = normalize(vec3(VERTEX.x,0.42,VERTEX.z));
					VERTEX.xz *= 0.84;
					VERTEX.y += 0.08-0.22*radius;
				}
			} else {
				VERTEX.z *= 0.60;
				VERTEX.x *= 0.97+0.26*VERTEX.y;
				VERTEX.y += 0.16*(0.5-abs(VERTEX.x));
			}
		} else if (material==30.) {
			// Flare the crown slightly above the leather hatband.
			VERTEX.xz *= 1.+VERTEX.y*0.11;
			VERTEX.y -= VERTEX.z*0.13*(VERTEX.y+0.5);
			object_p.x = UV.x*64.;
			object_p.z = n.y;
		} else {
			object_p.z = INSTANCE_CUSTOM.w;
			if (object_p.z==2.) {
				// A gathered edge under the jaw dips towards the knot.
				VERTEX.y += (VERTEX.x-0.1)*(0.45-0.42*VERTEX.y);
				VERTEX.xz *= 1.-VERTEX.y*0.22;
				object_p.x = UV.x*24.;
			} else if (object_p.z==3.) {
				VERTEX.x *= 1.-0.65*VERTEX.y;
				VERTEX.y += 0.38*VERTEX.x*(0.5-VERTEX.y);
			} else if (object_p.z==4.) {
				VERTEX.x *= 0.87+0.26*VERTEX.y;
			} else if (object_p.z==6.) {
				// Keep the integer cloth tag and encode the outward side
				// in its fractional part. Leave the flat ends plain.
				object_p.z = n.y>.9 ? 1. : 6.+.5*VERTEX.z*sign(INSTANCE_CUSTOM.z);
			}
		}
	} else if (material>26.5) {
		// Only the outer cap of each freight drum carries the optical face.
		if (NORMAL.y<0.9) { material = 2.0; }
	} else if ((material>13.5 && material<19.5 ? n.z : NORMAL.z)<0.9) { material = 0.0; }
	if (material>13.5 && material<19.5) {
		// Pane number is constant on both outer faces. The two banks have
		// matching seats even though the door interrupts the inner wall.
		object_p.z = INSTANCE_CUSTOM.w;
	} else if (material==10. && INSTANCE_CUSTOM.w<0.) {
		// The western halt uses its own two-colour nameboard.
		object_p.z = 2.;
	} else if (material==26.0) {
		object_p.y = (p.y+size.y*0.5)/0.13;
	} else if(material==5.0) {
		// Project the plank count once per vertex, including the end grain.
		if (INSTANCE_CUSTOM.x==38. || (INSTANCE_CUSTOM.w==80. && n.y<0.7)) {
			// Use metres on the rim and the retaining boards below it.
			bool posts = NORMAL.z>0.9 && !platform_cutaway;
			object_p = vec3(metres.x,INSTANCE_CUSTOM.x==38. ? -2. : (n.x>.9 ? -4. : (posts ? -1. : -3.)),p.y);
			metres.y *= 2.6;
		} else {
			object_p.x = (VERTEX.x+0.5)*INSTANCE_CUSTOM.w;
			object_p.y = NORMAL.y>0.9 ? (INSTANCE_CUSTOM.w==80. ? 1. : (INSTANCE_CUSTOM.w==62. ? 2. : 0.)) : 0.;
			metres = n.y>0.7 ? p.zx : metres;
		}
	} else if(material==1.0) {
		metres = UV*vec2(3.14159*size.x,size.y);
		if (INSTANCE_CUSTOM.w==48. && n.y<0.1) {
			object_p = vec3(48.*UV.x,p.y-0.005,2.);
			metres = metres.yx;
		}
	} else if(size.y > max(size.x,size.z) && n.y<0.7) {
		metres = metres.yx;
	}
	metres += INSTANCE_CUSTOM.yz;
	if (occupied && material>15.5 && material<17.5) {
		// Glazing overrides the timber finish. Reuse its coordinates for
		// the atlas cell and shift the profile gently above the seat back.
		int slot = (object_p.z>4. ? 2 : 0) + (material>16.5 ? 1 : 0);
		float profile = profiles[slot];
		// Interpolate the line of sight over each pane. Keep the atlas
		// index separate so a grazing view can never sample the next seat.
		vec3 eye = normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
		vec2 ray = vec2(dot(eye,normalize(MODEL_MATRIX[0].xyz)),eye.y);
		float phase = TIME*(1.3+0.12*profile)+float(slot)*2.3;
		metres = object_p.xy-ray*vec2(0.31,0.19);
		metres.x += (VERTEX.y+0.38)*(0.062*sin(phase)+0.027*sin(phase*2.));
		if (slot==3 && profile==profiles.x) metres.x = -metres.x;
		object_p.z = profile;
	}
}

float cart_shade(vec2 at, vec4 pose, float weight) {
	vec2 delta = at-pose.xy;
	vec2 p = abs(vec2(dot(delta,pose.zw),dot(delta,vec2(-pose.w,pose.z))));
	// Body fades out 0.30 m beyond its edges. Even the outer tire
	// ends at 0.324 + sqrt(0.012), inside the same rectangle.
	if (p.x>0.471 || p.y>0.481) return 0.;
	vec2 edge = max(p-vec2(0.17,0.18),vec2(0.));
	float body = 1.-smoothstep(0.,0.09,dot(edge,edge));
	if (weight<0.) return 0.82*body;
	// Fold the footprint around both axes to cover all four wheels.
	vec2 hub = p-vec2(0.324,0.186);
	float tire = 1.-smoothstep(0.,0.012,dot(hub,hub));
	return weight*(0.64*body+0.47*tire);
}

void fragment(){
	vec3 paint = COLOR.rgb;
	bool stone = (material>2.5 && material<3.5) || (material< -1.5 && material> -3.5);
	bool roof = material>3.5 && material<4.5;
	bool metal = (material< -11.5 && material> -12.5) || (material>1.5 && material<2.5) || (material>33.5 && material<89.5);
	bool jacket = material< -11.5 && material> -12.5;
	// Three full repeats around the boiler. The texture follows the
	// barrel through curves, and its wrap closes at the underside.
	bool wheel_face = material>6.5 && material<7.5;
	bool cylinder = (material>33.5 && material<89.5);
	bool chest = material< -13.5 && material> -14.5;
	vec4 surface = (jacket || wheel_face || cylinder || material< -29.5) ? texture(rolled,jacket ? vec2(metres.x,object_p.z*3.) : metres) :
		((stone || roof || chest) ? texture(rock,metres*0.57) : texture(wood,metres*vec2(0.32,0.92)));
	vec3 tex = surface.rgb;
	float wear = tex.r;
	vec3 N = normalize(NORMAL);
	vec2 slope = (tex.gb-0.5)*((metal || wheel_face) ? 0.12 : 0.49);
	NORMAL = normalize(N + TANGENT*slope.x + BINORMAL*slope.y);
	ALBEDO = paint * (stone ? 0.22+wear*1.05 : 0.18+wear*0.93);
	ROUGHNESS = 0.84;
	// The base texture and final metal pass suffice for plain wood,
	// stone and iron. Only staves and tin need extra work in this group.
	if (material>=0. && material<4.5) {
		if (abs(material-1.)<0.1 && object_p.z>1.5) {
			// Integral count around the tank keeps the last stave flush with the first.
			float u = object_p.x;
			float aa = clamp(fwidth(u)*0.5,0.004,0.49);
			float fade = 1.-smoothstep(0.18,0.49,aa);
			float d = abs(fract(u)-0.5);
			float groove = smoothstep(0.461-aa,0.49+aa,d);
			float tint = fract(floor(u)*0.618);
			float h = object_p.y;
			float runoff = smoothstep(0.36,0.82,-h+wear*0.14+tint*0.08);
			ALBEDO *= (1.-0.47*runoff)*(1.+fade*(0.38*(tint-0.5)-0.68*groove));
			float dy = clamp(fwidth(h)*0.5,0.001,0.039);
			float ring = abs(h-round(h/0.36)*0.36);
			float iron = 1.-smoothstep(0.016-dy,0.019+dy,ring);
			float bolt = 1.-smoothstep(0.009-dy,0.012+dy,length(vec2((fract(u*0.25)-0.5)*0.5,ring)));
			ALBEDO *= 0.61+0.39*smoothstep(0.016,0.048,ring);
			ALBEDO = mix(ALBEDO,vec3(0.079,0.048,0.036)*(0.39+wear)+bolt*0.24*fade,iron);
			METALLIC = iron*0.61;
			ROUGHNESS -= iron*0.43;
		} else if (abs(material-1.0)<0.1) {
			float seam = abs(fract(metres.x*7.0)-0.5);
			ALBEDO *= (0.65 + 0.35*smoothstep(0.0,0.065,seam));
		} else if (roof && object_p.z>2.) {
			// Water leaves tracks running down the fall of each tin sheet.
			float u = object_p.x;
			float h = object_p.y;
			float batch = fract(floor(u)*0.618+0.23);
			float rain = texture(rock,metres*vec2(2.7,0.093)).r;
			float dark = 1.-smoothstep(0.,0.26,h+rain*0.12);
			float oxide = smoothstep(0.13,0.72,wear*0.55+rain*0.33+batch*0.26);
			vec3 tin = mix(vec3(0.122,0.106,0.089),paint*1.84,oxide);
			float du = clamp(fwidth(u)*0.5,0.001,0.38);
			float dh = clamp(fwidth(h)*0.5,0.001,0.06);
			float fold = abs(fract(u+0.5)-0.5);
			float shade = smoothstep(0.02-du,0.14+du,fold);
			// One overlapping transverse lap on the longer slopes.
			float lap = h-(0.87+0.17*step(0.5,fract(floor(u)*0.5)));
			float joint = 1.-smoothstep(0.004-dh,0.013+dh,abs(lap));
			float lip = 1.-smoothstep(0.003-dh,0.009+dh,abs(lap-0.016));
			float fade = 1.-smoothstep(0.014,0.055,dh);
			ALBEDO = tin*(0.53+wear*0.54+0.42*batch)*(0.55+0.45*shade)*(1.-dark*0.51);
			ALBEDO *= 1.+fade*(0.4*lip-0.56*joint);
			METALLIC = 0.53-0.35*oxide;
			ROUGHNESS = 0.39+0.29*oxide;
		} else if (roof) {
			float rust = smoothstep(0.39,0.78,wear);
			vec3 aged = mix(vec3(0.085,0.073,0.063),paint*1.46,rust);
			float seam = abs(fract(metres.x*4.0)-0.5);
			ALBEDO = aged * (0.67+0.49*wear) * (0.84+0.16*smoothstep(0.,0.08,seam));
			METALLIC = 0.28;
			ROUGHNESS = 0.56;
		}
	} else if (material>13.5 && material<19.5) {
		// Varnished sash, raised brass bead and a small center catch.
		vec2 p = object_p.xy;
		float aa = clamp(fwidth(p.x)*0.52,0.006,0.21);
		float rim = max(abs(p.x),abs(p.y)*0.936);
		float rail = abs(p.y-0.212);
		float glass = (1.-smoothstep(0.397-aa,0.409+aa,rim))*smoothstep(0.013-aa,0.023+aa,rail);
		float bead = 1.-smoothstep(0.006-aa,0.016+aa,abs(rim-0.437));
		float latch = 1.-smoothstep(0.017-aa,0.024+aa,max(rail,abs(p.x)*0.28));
		vec3 frame = mix(vec3(0.067,0.019,0.008),vec3(0.61,0.29,0.074),max(bead,latch));
		float pane = object_p.z;
		float blind = smoothstep(-aa,aa,p.y-(pane<4.?0.058:-0.103))*float(material>17.5);
		float gradient = 1.-smoothstep(0.34,0.47,rim);
		float dim = (1.-0.77*blind)*(0.49+0.51*gradient);
		vec3 portrait = vec3(0.);
		// Look past the near sash toward a seat set back from the glass.
		if (occupied && material>15.5 && material<17.5) {
			vec2 uv = clamp(metres*vec2(1.,-1.)+0.5,0.01,0.99);
			float profile = round(object_p.z);
			vec2 cell = vec2(mod(profile,4.),floor(profile*.25));
			// The alpha channel casts the silhouette. Daylight across the
			// lap and face fades as the lamp behind the seat brightens.
			vec4 guest = texture(travelers,(uv+cell)*vec2(0.25,0.5));
			portrait = guest.rgb*guest.a*dim*(1.-.94*dusk);
			dim *= 1.-guest.a*.961;
		}
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,N);
		float horizon = ray.y+p.y*0.27+0.043*abs(ray.x+p.x*0.25);
		float sky = smoothstep(-0.163,-0.095,horizon);
		vec3 valley = mix(vec3(0.14,0.059,0.029),vec3(0.061,0.148,0.197),sky);
		float fill = 0.62+0.38*max(0.,1.-length(p*vec2(1.7,1.35)));
		vec3 room = mix(vec3(0.077,0.086,0.079),vec3(0.23,0.105,0.037),blind);
		ALBEDO = mix(frame,portrait*.54+dim*room+valley*(0.26+0.63*dim)*(1.-0.82*dusk),glass);
		ROUGHNESS = 0.31+0.19*(1.-glass);
		NORMAL = N;
		EMISSION = glass*(portrait*.19+vec3(1.,0.396,0.074)*dim*fill*(material<14.5 ? 0.35 : 1.47)*dusk);
	} else if (material>89.5) {
		// Scuffed edges reveal the honey-coloured wood below the enamel.
		float piece = round(material);
		vec3 q = object_p;
		float aa = clamp(.55*fwidth(q.y),.003,.18);
		float edge = min(abs(q.y),length(q.xz));
		float rim = 1.-smoothstep(.47-aa,.5+aa,edge);
		float fine = 1.-smoothstep(.035,.15,aa);
		float cut = (1.-rim)*smoothstep(.36,.73,wear)*fine;
		vec3 tint = paint;
		vec3 gold = vec3(.92,.52,.135);
		vec3 dark = vec3(.065,.021,.009);
		float seam = 0.;
		if (piece==91. || piece==93.) {
			float d = abs(q.y+(piece==91. ? .36 : .39));
			tint *= .61+.39*smoothstep(.06-aa,.075+aa,d);
			seam = 1.-smoothstep(.017-aa,.026+aa,d);
		} else if (piece==92. && q.z>.12) {
			float x = abs(q.x);
			float ax = clamp(fwidth(q.x)*.55,.005,.2);
			float v = q.y-.15-x*1.44;
			tint *= .54+.46*smoothstep(.01-ax,.025+ax,x);
			tint = mix(tint,vec3(.86,.69,.43),smoothstep(-aa,aa,v));
			float button = length(vec2(x,q.y+.305-.19*clamp(round((q.y+.305)/.19),0.,2.)));
			seam = 1.-smoothstep(.03-ax,.046+ax,button);
			float scarf = 1.-smoothstep(.07-aa,.10+aa,abs(v+.04));
			tint = mix(tint,vec3(.49,.034,.012),scarf);
		} else if (piece==96.) {
			tint = mix(tint,dark,1.-smoothstep(-.20-aa,-.17+aa,q.y));
			seam = 1.-smoothstep(.019-aa,.041+aa,abs(q.y+.2));
		} else if (piece==97.) {
			tint *= .42+.58*smoothstep(-.26-aa,-.23+aa,q.y);
		}
		tint = mix(tint,gold,seam*fine);
		ALBEDO = mix(tint*(.58+.69*wear),vec3(.56,.265,.084),cut*.31);
		ROUGHNESS = .35+.17*wear;
		// Carved facets catch a small glint along the shaved ends.
		vec3 plane = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL = normalize(mix(N,plane*sign(dot(N,plane)),.35*fine)+.32*(NORMAL-N));
	} else if (material>33.5) {
		vec3 bronze = vec3(0.67,0.32,0.078);
		vec3 iron = vec3(0.065,0.046,0.042);
		if (material<34.5) {
			float edge = abs(object_p.y);
			float aa = clamp(fwidth(edge)*0.5,0.001,0.055);
			float band = 1.-smoothstep(0.016-aa,0.023+aa,abs(edge-0.423));
			float lip = smoothstep(0.463-aa,0.467+aa,edge);
			float groove = 1.-smoothstep(.002-aa,.006+aa,abs(edge-.384));
			float line = 1.-smoothstep(.002-aa,.005+aa,abs(edge-.363));
			float fine = 1.-smoothstep(.003,.023,aa);
			vec3 shell = mix(vec3(.045,.055,.069),vec3(.164,.087,.055),smoothstep(.37,.83,surface.a));
			shell *= 1.-.44*groove*fine;
			paint = mix(mix(shell,bronze,max(band,line*fine)),iron,lip);
			paint += vec3(.42,.32,.13)*band*smoothstep(.422-aa,.432+aa,edge);
			paint *= .52+.48*smoothstep(.327,.41,edge)+.35*(1.-smoothstep(.25,.33,edge));
		} else {
			vec2 p = abs(object_p.xz)*2.;
			float r = length(p);
			float aa = clamp(fwidth(r)*0.5,0.008,0.22);
			float ring = 1.-smoothstep(0.027-aa,0.039+aa,abs(r-0.56));
			// Reflect one octant to place eight studs without a polar seam.
			p = vec2(max(p.x,p.y),min(p.x,p.y));
			float d = min(length(p-vec2(0.76,0.)),length(p-vec2(0.5374)));
			float stud = 1.-smoothstep(0.067-aa,0.086+aa,d);
			float hub = 1.-smoothstep(0.31-aa,0.34+aa,r);
			float rim = 1.-smoothstep(.018-aa,.032+aa,abs(r-.927));
			float washer = 1.-smoothstep(.091-aa,.13+aa,d);
			paint = mix(iron*(1.-.8*washer),bronze,max(stud,max(rim,max(ring,hub))));
			paint *= .57+.43*smoothstep(.26,.31,r)+.36*(1.-smoothstep(.1,.24,r));
		}
		ALBEDO = paint*(0.44+0.55*wear);
	} else if (material>31.5) {
		bool lid = material>32.5;
		float plank = lid ? object_p.z*5.+0.5 : object_p.x;
		float aa = clamp(fwidth(plank)*0.5,0.006,0.49);
		float groove = smoothstep(0.45-aa,0.493+aa,abs(fract(plank)-0.5));
		float tint = fract(floor(plank)*0.618);
		ALBEDO *= mix(0.82+0.38*tint-0.64*groove,0.94,smoothstep(0.19,0.48,aa));
		if (lid) {
			float r = length(object_p.xz);
			float blur = clamp(fwidth(r)*0.5,0.003,0.09);
			float rim = smoothstep(0.405-blur,0.419+blur,r);
			float plug = length(object_p.xz-vec2(0.18,0.));
			// Offset the cooper's iron to clear the bung.
			vec2 stamp = (object_p.xz+vec2(0.105,0.)) / 0.45 + 0.5;
			float ink = texture(signs,vec2((clamp(stamp.x,0.002,0.998)+object_p.y)/3.,stamp.y)).r;
			ALBEDO *= 1.-ink*(0.94-0.22*wear)*(1.-smoothstep(0.06,0.19,aa));
			ALBEDO *= 1.-0.71*rim+0.9*smoothstep(0.427-blur,0.446+blur,r);
			ALBEDO = mix(ALBEDO,vec3(0.071,0.029,0.012),1.-smoothstep(0.05-blur,0.063+blur,plug));
		} else {
			float h = abs(object_p.y);
			float edge = min(abs(h-0.32),abs(h-0.86));
			float blur = clamp(fwidth(object_p.y)*0.5,0.005,0.17);
			float hoop = 1.-smoothstep(0.047-blur,0.061+blur,edge);
			float lip = smoothstep(0.028-blur,0.051+blur,edge);
			float stud = length(vec2((fract(plank*0.25)-0.5)*1.5,edge));
			float rivet = 1.-smoothstep(0.017-blur,0.033+blur,stud);
			ALBEDO *= 0.54+0.46*smoothstep(0.05-blur,0.105+blur,edge);
			ALBEDO = mix(ALBEDO,vec3(0.036,0.031,0.029)*(0.5+wear+lip*1.86+rivet*3.),hoop);
			METALLIC = hoop*0.64;
			ROUGHNESS -= hoop*0.4;
		}
	} else if (material>28.5) {
		NORMAL = N;
		ALBEDO = paint*(0.86+0.12*wear);
		float detail = round(object_p.z);
		if (round(material)==30.) {
			float y = object_p.y;
			float aa = clamp(fwidth(y),0.014,0.22);
			float band = 1.-smoothstep(-0.23-aa,-0.23+aa,y);
			float cord = 1.-smoothstep(0.,0.057+aa,abs(y+0.20));
			float width = fwidth(object_p.x);
			float stripe = 1.-smoothstep(0.04,0.21,abs(fract(object_p.x)-0.5));
			float fine = (1.-smoothstep(0.18,0.66,width))*(1.-object_p.z);
			ALBEDO += vec3(0.19,0.19,0.17)*stripe*fine;
			ALBEDO = mix(ALBEDO,vec3(0.028,0.014,0.009),band);
			ALBEDO += vec3(0.69,0.35,0.088)*cord*(1.-smoothstep(0.06,0.21,aa));
		} else if (material<29.5 && detail==6.) {
			vec2 q = object_p.xy*vec2(1.,.66);
			float aa = max(.004,.5*max(fwidth(q.x),fwidth(q.y)));
			float fine = 1.-smoothstep(.035,.095,aa);
			if (fine>0.) {
				float hem = 1.-smoothstep(.009-aa,.019+aa,abs(abs(q.y)-.254));
				float d = object_p.z>6. ? length(q) : 1.;
				float stud = 1.-smoothstep(.091-aa,.11+aa,d);
				float rim = 1.-smoothstep(.114-aa,.132+aa,d);
				vec3 linen = ALBEDO*(1.-.52*hem-.23*smoothstep(.255,.33,abs(q.y)));
				vec3 brass = vec3(.94,.47,.095)*(.54+.64*smoothstep(.04,.092,d));
				brass += vec3(.42,.33,.17)*(1.-smoothstep(.01,.052,length(q-vec2(.026,.032))));
				ALBEDO = mix(ALBEDO,mix(linen*(1.-.78*rim),brass,stud),fine);
				METALLIC = .54*stud*fine;
				ROUGHNESS -= .52*stud*fine;
			}
		} else if (material<29.5 && detail==4.) {
			// Press the engine number into a brass shield.
			vec2 p = object_p.xy;
			float aa = clamp(fwidth(p.y),0.012,0.2);
			float edge = max(abs(p.x),abs(p.y));
			float bar = max(abs(p.x)-0.23,abs(p.y-0.23)-0.06);
			float stem = max(abs(p.x-0.51*p.y-0.034)-0.067,abs(p.y+0.04)-0.24);
			float seven = 1.-smoothstep(-aa,aa,min(bar,stem));
			ALBEDO *= 0.95+0.28*p.y;
			ALBEDO += vec3(0.39,0.28,0.16)*smoothstep(0.36-aa,0.45+aa,edge);
			ALBEDO = mix(ALBEDO,vec3(0.058,0.014,0.006),seven*(1.-smoothstep(0.09,0.2,aa)));
			METALLIC = 0.4;
			ROUGHNESS = 0.35;
		} else if (material<29.5 && (detail==2. || detail==3.)) {
			vec2 p = object_p.xy;
			if (detail==3.) { p.x *= 2.; p.y *= 1.6; }
			vec2 cell = abs(fract(p*vec2(1.,2.)+0.5)-0.5);
			float aa = clamp(max(fwidth(p.x),2.*fwidth(p.y)),0.015,0.48);
			float diamond = 1.-smoothstep(0.12-aa,0.22+aa,cell.x+cell.y);
			float hem = 1.-smoothstep(0.012,0.045+aa,abs(p.y+0.36));
			ALBEDO *= 0.72+0.28*cos(14.*p.y+sin(p.x*1.57));
			ALBEDO = mix(ALBEDO,vec3(0.84,0.64,0.38),max(diamond,hem)*0.77*(1.-smoothstep(0.14,0.48,aa)));
		}
	} else if (material>27.5) {
		// One continuous steel mainspring around the square arbor.
		vec2 p = object_p.xz;
		float r = length(p);
		float turn = r*12.0-atan(p.y,p.x)*0.159155;
		float aa = clamp(fwidth(r)*8.,0.015,0.5);
		float strip = 1.-smoothstep(0.13-aa,0.17+aa,abs(fract(turn)-0.5));
		float glint = 0.51+0.42*abs(dot(normalize(p+0.0001),vec2(0.71,0.704)));
		ALBEDO = vec3(0.028,0.021,0.018)+vec3(0.78,0.82,0.85)*strip*glint;
		ROUGHNESS = 0.39;
		METALLIC = 0.34;
	} else if (material>26.5) {
		// Convex reflection over a blue-green objective in its brass cell.
		vec2 p = object_p.xz;
		vec3 offset = mat3(MODEL_MATRIX)*vec3(p.x,0.,p.y);
		vec3 lens = normalize(N+mat3(VIEW_MATRIX)*offset*3.1);
		vec3 sky = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,lens);
		float rim = smoothstep(0.34,0.5,length(p));
		float light = smoothstep(-0.08,0.14,sky.y);
		float glint = smoothstep(0.91,0.997,dot(sky,normalize(vec3(0.25,0.31,-1.))));
		ALBEDO = paint*(0.85-0.6*rim)+vec3(0.31,0.47,0.61)*light;
		EMISSION = vec3(0.14,0.23,0.27)*(light+rim*0.32)+vec3(1.5,1.38,1.14)*glint;
		ROUGHNESS = 0.17;
		NORMAL = lens;
	} else if (material>25.5) {
		// Filter the narrow lap shadows to their average at valley scale.
		float phase = fract(object_p.y);
		float aa = min(0.5,fwidth(object_p.y));
		float seam = 1.-smoothstep(0.016-aa,0.082+aa,min(phase,1.-phase));
		float lip = 1.-smoothstep(0.0,0.045+aa,abs(phase-0.915));
		float relief = 0.78+0.22*phase-0.55*seam+0.2*lip;
		ALBEDO *= mix(relief,0.85,smoothstep(0.12,0.5,aa));
	} else if (material>9.5) {
		vec2 face = object_p.xy*vec2(1.0,-1.0)+0.5;
		bool halt = material<10.5 && object_p.z>1.;
		if (material>23.5) {
			face.x = (face.x+round(material)-24.)*0.5;
			face.y = 0.625+face.y*0.375;
		} else if (!halt) {
			float row = material>22.5 ? 4.0 : round(material)-10.0;
			face.y = (face.y+row)*0.125;
		}
		vec2 ink = texture(signs,face).rg;
		vec3 enamel = vec3(1.0,0.81,0.49)*(0.81+0.33*wear);
		if (halt) {
			ALBEDO = mix(ALBEDO,enamel*vec3(.86,.63,.27),ink.g);
			EMISSION = enamel*(.47*ink.r+vec3(.28,.17,.075)*ink.g)+COLOR.rgb*.12;
		}
		ALBEDO = mix(ALBEDO,enamel,ink.r);
	} else if (material>7.5) {
		// Two forged spike heads staggered across each rail foot.
		float seat_x = abs(object_p.x);
		float offset = abs(seat_x-object_p.y)-0.38;
		float inner = seat_x+object_p.y-0.38;
		if (abs(inner)<abs(offset)) { offset = inner; }
		float width = max(fwidth(object_p.x),fwidth(object_p.z));
		// Split ends taper back towards the rail seat. The centre
		// coordinate is constant over the tie, even around a curve.
		float end = .575+object_p.y-seat_x;
		if (end<.16 && width<.024) {
			float seed = fract((metres.x-object_p.x)*1.36+sign(object_p.x)*.31);
			float check = abs(object_p.z-.083*(seed-.5)+.009*(wear-.5)+end*(seed-.5)*.23);
			float fade = 1.-smoothstep(.004,.024,width);
			float split = 1.-smoothstep(.0007,.0035+width*.5,check);
			ALBEDO *= 1.+fade*(.22-.94*split)*(1.-smoothstep(.0,.06+.10*seed,end));
		}
		// Measure derivatives before branching. The seat ends at 79 mm
		// and the filtered head reaches at most 48 + 16 + 18 mm.
		if (abs(offset)<0.082) {
			vec2 p = vec2(abs(offset)-0.048,object_p.z-sign(offset)*0.021);
			float aa = clamp(width*0.5,0.001,0.018);
			float edge = max(max(abs(p.x),abs(p.y)*1.26),.63*abs(p.x)+.79*abs(p.y));
			float fade = 1.-smoothstep(0.016,0.048,width);
			float spike = (1.-smoothstep(0.016-aa,0.016+aa,edge))*fade;
			float seat = 1.-smoothstep(0.027,0.079,abs(offset));
			ALBEDO *= (1.-0.67*seat)*(1.-0.48*(1.-smoothstep(0.014,0.03,edge))*fade);
			float lip = smoothstep(0.006,0.014,p.y-0.36*p.x);
			ALBEDO = mix(ALBEDO,vec3(0.053,0.043,0.034)+0.24*lip,spike);
			NORMAL = normalize(mix(NORMAL,N+TANGENT*(p.x*23.)+BINORMAL*(p.y*29.),spike));
			ROUGHNESS -= 0.28*spike;
			METALLIC = 0.52*spike;
		}
	} else if (material>6.5) {
		// The continuous steel tread needs no face decoration.
		vec2 disk = object_p.xz*2.;
		float radius = length(disk);
		float aa = clamp(fwidth(radius),0.012,0.23);
		vec3 wheel = vec3(0.24,0.225,0.21);
		ROUGHNESS = 0.29;
		METALLIC = 0.54;
		if (object_p.y>0.9) {
			float tire = smoothstep(0.90-aa,0.90+aa,radius);
			float rim = smoothstep(0.72-aa,0.72+aa,radius);
			float hub = 1.-smoothstep(0.25-aa,0.25+aa,radius);
			wheel = mix(vec3(0.125,0.026,0.014),vec3(0.52,0.061,0.016),rim);
			wheel = mix(wheel,vec3(0.8,0.42,0.12),hub);
			wheel = mix(wheel,vec3(0.19,0.17,0.16),tire);
			ROUGHNESS = 0.47-tire*0.18;
			METALLIC = 0.37;
			// Fade the turned profile before the lip becomes subpixel.
			if (aa<0.13) {
				float detail = 1.-smoothstep(0.045,0.13,aa);
				vec4 bands = 1.-smoothstep(vec4(0.),vec4(.065,.115,.115,.043)+aa,
					abs(radius-vec4(.22,.34,.66,.925)));
				float bevel = dot(bands,vec4(.86,.39,-.48,.62));
				vec3 radial = disk.x*TANGENT+disk.y*BINORMAL;
				NORMAL = normalize(NORMAL+radial*(bevel*detail/max(radius,.18)));
				float seat = 1.-smoothstep(.09,.09+aa*2.,radius);
				wheel *= 1.+detail*dot(bands,vec4(.36,-.64,-.47,1.65));
				wheel = mix(wheel,vec3(.092,.056,.034),detail*seat);
				ROUGHNESS -= detail*(.17*hub+.09*bands.w);
			}
		}
		ALBEDO = wheel*(0.47+0.79*wear);
	} else if (material>5.5) {
		// Kerosene lamp. The brass rim, silvered bowl and flame share
		// one cap. Offset the wick behind the glass as the viewer moves.
		vec2 face = object_p.zx*2.;
		float r = length(face);
		float aa = clamp(fwidth(r),0.012,0.17);
		float glass = 1.-smoothstep(0.76-aa,0.76+aa,r);
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 axis = mat3(INV_VIEW_MATRIX)*N;
		vec2 shift = vec2(dot(eye,cross(axis,vec3(0.,1.,0.))),-eye.y);
		vec2 flame = face + shift*0.30;
		flame.x *= 1.9+flame.y*1.4;
		float fire = 1.-smoothstep(0.11-aa,0.32+aa,length(flame));
		float ring = 1.-smoothstep(0.015,0.08+aa,abs(r-0.62));
		float lip = 1.-smoothstep(0.02,0.075+aa,abs(r-0.86));
		float haze = max(0.,1.-r*1.32);
		float shine = 1.-smoothstep(0.03,0.14+aa,length(face-vec2(-0.31,0.36)+shift*0.4));
		ALBEDO = mix(paint*(0.34+lip),vec3(0.13,0.053,0.018),glass);
		METALLIC = 0.68-0.47*glass;
		ROUGHNESS = 0.21;
		EMISSION = glass*(vec3(1.,0.44,0.085)*(0.15+1.37*haze+ring*0.68)
			+ vec3(4.,3.2,1.4)*fire + vec3(1.45,1.62,1.8)*shine);
		// The shallow barrel belongs to No. 7. Let the polished bowl
		// reflect the burner and the convex pane catch the open sky.
		if (object_p.y<0.1 && aa<0.12) {
			vec2 q = face+shift*0.16;
			float radius = length(q);
			float band = 1.-smoothstep(0.01,0.045+aa,abs(radius-0.634));
			float caustic = 1.-smoothstep(0.0,0.19+aa,abs(radius-0.52));
			float rim = 1.-smoothstep(0.005,0.026+aa,abs(r-0.72));
			vec2 wick = face+shift*0.39;
			float taper = smoothstep(-0.17,0.33,wick.y);
			wick.x += 0.024*taper*sin(TIME*4.6+wick.y*6.);
			float tongue = length(vec2(wick.x*(1.85+1.7*taper),wick.y-0.055));
			float core = 1.-smoothstep(0.13-aa,0.25+aa,tongue);
			float burner = (1.-smoothstep(0.065,0.09+aa,abs(wick.x))) *
				(1.-smoothstep(-0.16-aa,-0.16+aa,wick.y));
			float collar = (1.-smoothstep(0.13,0.15+aa,abs(wick.x))) *
				(1.-smoothstep(0.023,0.041+aa,abs(wick.y+0.245)));
			float glow = 1./(1.+13.*dot(wick,wick));
			vec3 lit = vec3(1.,0.41,0.088)*(0.095+1.35*glow+0.29*caustic+0.15*rim)
				+ vec3(1.,0.62,0.2)*band*(0.34-0.29*q.y);
			lit *= 1.-0.88*max(burner,collar);
			lit += vec3(1.,0.49,0.09)*collar*(0.16+0.23*smoothstep(-0.07,0.09,wick.x));
			lit += vec3(4.2,3.35,1.62)*core;
			vec2 pane = face-shift*0.55;
			float bow = pane.y+0.29*pane.x*pane.x;
			float arc = 1.-smoothstep(0.012,0.043+aa,abs(bow-0.47));
			float glint = 1.-smoothstep(0.018,0.082+aa,length(pane-vec2(-0.32,0.415)));
			lit += vec3(0.63,0.83,1.)*(glint*1.28+arc*0.19*(1.-smoothstep(0.15,0.73,abs(pane.x)))+0.075*smoothstep(0.36,0.53,bow));
			EMISSION = mix(EMISSION,glass*lit,1.-smoothstep(0.042,0.12,aa));
		}
	} else if (material>4.5 && object_p.y< -0.5) {
		// The sixteen posts are spaced five deck boards apart.
		float x = object_p.x;
		float y = object_p.z;
		float post = abs(fract((x+4.7)/0.625+0.5)-0.5)*0.625;
		vec2 pixel = max(fwidth(object_p.xz),vec2(0.0001));
		if (abs(object_p.y+2.)<0.5) {
			vec2 d = vec2(post,y);
			float aa = max(pixel.x,pixel.y)*0.52;
			float fade = 1.-smoothstep(0.009,0.032,aa);
			float plate = 1.-smoothstep(0.026-aa,0.027+aa,max(post,abs(y)));
			float head = 1.-smoothstep(0.013-aa,0.015+aa,length(d));
			float glint = smoothstep(-0.009,0.012,y);
			ALBEDO *= 0.8+0.46*smoothstep(-0.04,0.04,y);
			ALBEDO = mix(ALBEDO,vec3(0.037,0.026,0.021),fade*plate);
			ALBEDO = mix(ALBEDO,vec3(0.095,0.072,0.055)+0.43*glint,fade*head);
			ROUGHNESS -= 0.42*head*fade;
		} else if (object_p.y< -3.5) {
			// Both short ends of the boardwalk. The transverse planks
			// bear on two longitudinal timbers tied at each joist.
			float aa = max(pixel.x,pixel.y)*.5;
			float fade = 1.-smoothstep(.012,.045,aa);
			float gap = min(abs(y+.036),abs(y-.101));
			float split = smoothstep(.001,.008+aa,gap);
			float light = smoothstep(-.169,-.093,y);
			ALBEDO *= (.51+.49*light)*mix(.93,.25+.75*split,fade);
			if (y>.101) {
				// Follow the unbroken outside plank to the track.
				ALBEDO *= 1.+fade*(.17+.23*smoothstep(.158,.17,y));
			} else if (fade>0.) {
				// Align with the paired nail heads on the deck above.
				float dx = abs(mod(x+1.58+.395,.79)-.395);
				vec2 d = vec2(dx,abs(y+.035)-.068);
				float edge = max(dx-.044,abs(y+.035)-.117+max(0.,dx-.024));
				float plate = 1.-smoothstep(-aa,.002+aa,edge);
				float r = length(d);
				float washer = 1.-smoothstep(.021-aa,.024+aa,r);
				float head = 1.-smoothstep(.012-aa,.014+aa,r);
				vec3 iron = vec3(.057,.041,.03)*(.45+wear+smoothstep(-.009,.0,edge));
				iron *= 1.-.63*washer;
				iron += vec3(.31,.21,.12)*head*(.38+smoothstep(-.01,.01,d.y));
				ALBEDO = mix(ALBEDO,iron,plate*fade);
				ROUGHNESS = mix(ROUGHNESS,.53-.21*head,plate*fade);
				METALLIC = .48*plate*fade;
			}
		} else {
			// Two courses sit in the shade of the projecting cap.
			float gap = abs(y+0.041);
			float reveal = smoothstep(0.002,0.008+pixel.y*0.35,gap);
			float shade = smoothstep(-0.18,-0.073,y)*(1.-smoothstep(0.039,0.098,y));
			float pier = object_p.y> -1.5 ? smoothstep(0.042,0.092,post) : 1.;
			pier = mix(pier,1.,smoothstep(0.043,0.15,pixel.x));
			reveal = mix(reveal,0.96,smoothstep(0.017,0.061,pixel.y));
			ALBEDO *= (0.34+0.43*shade)*(0.47+0.53*pier);
			ALBEDO *= mix(0.18,0.81+0.27*step(-0.041,y),reveal);
		}
	} else if (material>4.5) {
		// Fade the joints as boards become smaller than a pixel.
		float board = object_p.x;
		float aa = fwidth(board);
		float joint = abs(fract(board)-0.5);
		float seam = smoothstep(0.449-aa*0.5,0.49+aa*0.5,joint);
		float tint = fract(floor(board)*0.618);
		float grain = 0.87+0.26*tint-0.59*seam;
		ALBEDO *= mix(grain,0.97,smoothstep(0.24,0.97,aa));
		// A worn path along the front edge.
		ALBEDO *= 1.+0.16*smoothstep(0.13,0.44,object_p.z);
		if (object_p.y>0.5 && object_p.y<1.5) {
			vec2 deck = vec2((board-40.)*0.125,4.65+object_p.z*3.4);
			// Two recessed nail heads per plank over each joist.
			// No contribution past the fade or outside the widest
			// filtered radius (8 mm head plus 12 mm antialiasing).
			if (aa<0.23) {
				float joist = mod(deck.y-3.07+0.395,0.79)-0.395;
				if (abs(joist)<0.021) {
					float nail = length(vec2((joint-0.265)*0.125,joist));
					float width = min(aa*0.0625,0.012);
					ALBEDO *= 1.-0.73*(1.-smoothstep(0.005-width,0.008+width,nail))*(1.-smoothstep(0.08,0.23,aa));
				}
			}
			if (!platform_cutaway && deck.y>4.) {
				float shade = 0.;
				// Only the end bays carry barrels. Their contact radius
				// is sqrt(0.091), about 302 mm.
				if (deck.x< -3.99 || deck.x>4.37) {
					vec2 d = deck-(deck.x<0. ? vec2(-4.3,5.4) : vec2(4.68,4.74));
					d.y = abs(d.y)-0.28;
					shade = 1.-smoothstep(0.033,0.091,dot(d,d));
				}
				// Platform garden, apple seedlings and harvest basket in planters.gd.
				if (deck.x>1.60 && deck.x<3.95 && abs(deck.y-5.6)<.32 && any(notEqual(garden_contact,vec3(0.)))) {
					if (deck.x>2.1) {
						vec2 d = deck-vec2(3.03,5.52);
						d.x -= clamp(round(d.x/.68),-1.,1.)*.68;
						shade = max(shade,garden_contact.x*(1.-smoothstep(.022,.048,dot(d,d))));
					} else {
						vec2 d = deck-vec2(1.835,5.55);
						d.x = abs(d.x)-.107;
						shade = max(shade,garden_contact.y*(1.-smoothstep(.0035,.009,dot(d,d))));
						vec2 gap = max(abs(deck-vec2(1.928,5.745))-vec2(.11,.074),vec2(0.));
						shade = max(shade,garden_contact.z*(1.-smoothstep(0.,.0016,dot(gap,gap))));
					}
				}
				// The water crane has a 276 mm cast base at water_crane.PIVOT.
				if (deck.y>5.97 && abs(deck.x-1.90)<.21) {
					vec2 d = deck-vec2(1.90,6.18);
					shade = max(shade,1.-smoothstep(.017,.042,dot(d,d)));
				}
				// Posts reach 87 mm from center plus sqrt(0.009) falloff.
				if (abs(deck.y-5.95)<0.183) {
					vec4 posts = abs(deck.x-vec4(-3.7,-2.,0.,1.7));
					float near_post = min(min(posts.x,posts.y),min(posts.z,posts.w));
					vec2 gap = max(vec2(near_post,abs(deck.y-5.95))-0.087,vec2(0.));
					shade = max(shade,1.-smoothstep(0.,0.009,dot(gap,gap)));
				}
				ALBEDO *= 1.-0.78*shade;
			}
		}
		// The home queue uses only the front strip. At branch stops the
		// carts cross the middle of the deck, including the near pair of wheels.
		if ((object_p.y>1.5 || (object_p.y>0.5 && object_p.x>55. && object_p.z>0.08)) && any(notEqual(contact_weight,vec3(0.)))) {
			vec2 at = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
			float shade = 0.;
			if (contact_weight.x!=0.) shade = cart_shade(at,cart_a,contact_weight.x);
			if (contact_weight.y!=0.) shade = max(shade,cart_shade(at,cart_b,contact_weight.y));
			if (contact_weight.z!=0.) shade = max(shade,cart_shade(at,cart_c,contact_weight.z));
			ALBEDO *= 1.-min(shade,0.94);
		}
	} else if (material< -29.5) {
		// Nine rounded ribs run the length of each sheet. At the cut
		// ends the folded edges follow the same profile as the top.
		float u = (object_p.x+.5)*9.;
		float wave = cos(6.2831853*u);
		float ribs = 1.-smoothstep(.16,.54,fwidth(u));
		vec3 zinc = mix(vec3(.195,.232,.269),vec3(.5,.52,.51),wear);
		METALLIC = .46;
		ROUGHNESS = .56-.29*wear;
		NORMAL = N;
		if (material< -30.5) {
			float tilt = .47*sin(6.2831853*u)*ribs;
			NORMAL = normalize(N+normalize(mat3(VIEW_MATRIX)*MODEL_MATRIX[0].xyz)*tilt);
			ALBEDO = zinc*(.88+.12*wave*ribs);
		} else {
			float v = (object_p.y+.5)*5.;
			float aa = clamp(fwidth(v),.005,.55);
			float face = v+.105*(1.-wave)*object_p.z*ribs;
			float layer = fract(face);
			float seam = min(layer,1.-layer);
			float fold = 1.-smoothstep(.04-aa,.095+aa,seam);
			float detail = 1.-smoothstep(.13,.48,aa);
			float lip = smoothstep(.70,.91,layer)*detail;
			float leaf = 1.-smoothstep(.05,.23,abs(fract(face*5.)-.5));
			float lines = leaf*(1.-smoothstep(.025,.095,aa));
			ALBEDO = zinc*(.79+.14*wave*ribs*object_p.z+.4*lip-.19*lines)*(1.-.86*fold*detail);
		}
	} else if (material< -27.5) {
		bool brass = material< -28.5;
		vec2 p = object_p.xy;
		float aa = max(.0003,.5*max(fwidth(p.x),fwidth(p.y)));
		float detail = 1.-smoothstep(.003,.011,aa);
		float edge = object_p.z-abs(p.x);
		float bevel = 1.-smoothstep(.0005,.005,edge);
		float along = abs(p.y);
		float shadow = brass ? 1. : .55+.45*smoothstep(.0,.046,.256-along);
		vec3 timber = COLOR.rgb*(.46+.96*wear)*shadow;
		float gold = brass ? .75 : 0.;
		if (detail>0.) {
			float groove = abs(edge-.007);
			float narrow = 1.-smoothstep(.0007-aa,.0016+aa,groove);
			float lip = 1.-smoothstep(.0007-aa,.0014+aa,abs(edge-.010));
			timber *= 1.-.61*detail*narrow;
			timber += vec3(.125,.061,.018)*lip*detail;
			if (brass) {
				// Slotted brass fasteners at both ends and the sash joints.
				float bolt = min(abs(along-.46),min(abs(along-.358),abs(p.y-.205)));
				vec2 q = vec2(p.x,bolt);
				float r = length(q);
				float screw = 1.-smoothstep(.006-aa,.008+aa,r);
				float slot = (1.-smoothstep(.0006-aa,.0012+aa,abs(p.x)))*screw;
				timber *= 1.-.68*detail*(1.-smoothstep(.007-aa,.010+aa,r));
				timber += vec3(.56,.31,.095)*(screw-slot)*detail;
			} else {
				float half_length = object_p.z>.05 ? .28 : .256;
				float margin = min(edge-.012,half_length-.028-along);
				float fillet = 1.-smoothstep(.0008-aa,.00165+aa,abs(margin));
				gold = detail*fillet;
				timber = mix(timber,vec3(.83,.43,.105)*(.61+.61*wear),gold);
			}
		}
		ALBEDO = timber*(1.-.38*bevel);
		METALLIC = .54*gold;
		ROUGHNESS = .48-.18*gold;
	} else if (material< -26.5) {
		float rise = object_p.y;
		float aa = clamp(fwidth(object_p.x)*.5,.0003,.01);
		float fine = 1.-smoothstep(.002,.007,aa);
		float edge = (object_p.z>.05 ? .0285 : .023)-abs(object_p.x);
		float grime = 1.-smoothstep(.028,.21,rise+.07*(wear-.5));
		float worn = smoothstep(.65,.88,wear+.19*grime);
		float chip = 1.-smoothstep(.0005-aa,.0035+aa,edge-.002*worn);
		float line = 1.-smoothstep(.0006-aa,.0015+aa,abs(edge-.006));
		ALBEDO = mix(paint*(.19+.83*wear),vec3(.31,.145,.06),chip*(.16+.74*worn)*fine);
		if (object_p.z>0.) {
			ALBEDO = mix(ALBEDO,vec3(.67,.335,.09),line*fine*(.72-.63*worn));
		}
		ALBEDO *= 1.-.58*grime;
		ROUGHNESS = .42+.25*grime+.19*worn;
	} else if (material< -24.5) {
		bool wall = material< -25.5;
		vec2 panel = object_p.xy;
		float u = (panel.x+.93)* (wall ? 9.615385 : 7.692308);
		float aa = clamp(fwidth(u)*.5,.002,.5);
		float fade = 1.-smoothstep(.12,.48,aa);
		float gap = fract(u+.5)-.5;
		float joint = 1.-smoothstep(.009-aa,.03+aa,abs(gap));
		float bevel = 1.-smoothstep(.006-aa,.024+aa,abs(gap-.046));
		float track = abs(abs(panel.x+.93)-.324);
		float polish = wall ? 0. : 1.-smoothstep(.008,.048,track);
		float v = wall ? abs(panel.y-1.34)-.417 : abs(panel.y)-.46;
		float nail = length(vec2((abs(gap)-.32)*.113,v));
		float pin = 1.-smoothstep(.004-aa*.1,.007+aa*.1,nail);
		vec3 timber = mix(vec3(.38,.14,.042),vec3(.61,.34,.124),polish);
		float shade = wall ? .78+.22*smoothstep(.83,1.1,panel.y) : 1.-.54*smoothstep(.19,.50,panel.y);
		ALBEDO = timber*(.38+.96*wear)*shade*(1.+fade*(.22*bevel-.71*joint-.82*pin+.093*sin(floor(u)*7.31)));
		ROUGHNESS = .79-.36*polish;
	} else if (material< -23.5) {
		// Three domed rivets and the rolled knuckle at the hinge pin.
		vec2 p = object_p.xy;
		float aa = max(.0005,max(fwidth(p.x),fwidth(p.y))*.5);
		float x = p.x+.029;
		float head = 1.-smoothstep(.009-aa,.011+aa,length(vec2(x-.095*round(x/.095),p.y)));
		float roll = 1.-smoothstep(.014-aa,.016+aa,abs(p.x-.146));
		float shine = .5+.5*cos((p.x-.146)*196.);
		ALBEDO += vec3(.37,.26,.15)*head*smoothstep(-.01,.01,p.y)+.21*roll*shine;
		metal = true;
	} else if (material< -22.5) {
		vec2 p = object_p.xy;
		float aa = max(.0005,max(fwidth(p.x),fwidth(p.y))*.5);
		float u = (p.x+.376)*8.;
		float seam = (fract(u+.5)-.5)*.125;
		float fade = 1.-smoothstep(.009,.035,aa);
		float bevel = 1.-smoothstep(.002-aa,.006+aa,abs(seam));
		float tint = fract((floor(u)+object_p.z)*.618);
		float dust = smoothstep(.39,.72,-p.y+.09*wear+.04*tint);
		ALBEDO = mix(ALBEDO,vec3(.26,.135,.052)*wear,.57*dust);
		ALBEDO *= 1.+fade*(.32*(tint-.5)-.79*bevel+.4*bevel*smoothstep(0.,.004,seam));
		// Cast brass backplate, with a keyway on the right as seen from town.
		vec2 q = p+vec2(.300,-.018);
		if (abs(q.x)<.088 && abs(q.y)<.202) {
			vec2 edge = abs(q)-vec2(.037,.125);
			float d = max(max(edge.x,edge.y),(edge.x+edge.y+.015)*.707);
			float plate = 1.-smoothstep(-aa,aa,d);
			float rim = 1.-smoothstep(.001-aa,.003+aa,abs(d+.006));
			float screw = 1.-smoothstep(.004-aa,.006+aa,length(vec2(q.x,abs(q.y)-.105)));
			vec2 hole = q+vec2(0.,.087);
			float cut = min(length(hole)-.007,max(abs(hole.x)-.003,abs(hole.y+.009)-.009));
			float key = object_p.z<0. ? 1.-smoothstep(-aa,aa,cut) : 0.;
			vec3 brass = vec3(.83,.42,.102)*(.52+.34*wear+.56*rim+.61*screw);
			brass *= 1.-.49*(1.-smoothstep(.009,.028,abs(q.x)))*(1.-smoothstep(.06,.08,abs(q.y)));
			ALBEDO *= .45+.55*smoothstep(.0,.014,d);
			ALBEDO = mix(ALBEDO,brass*(1.-.97*key),plate);
			ROUGHNESS -= .47*plate;
			METALLIC = .47*plate;
		}
	} else if (material< -21.5) {
		vec4 enamel = texture(dial,object_p.xy);
		// The last texel touches the rim at three o’clock. Keep clamped
		// edge samples from streaking out across the surrounding brass.
		vec2 offset = object_p.xy-.5;
		if (dot(offset,offset)<=.25 && enamel.a>=.5) {
			ALBEDO = enamel.rgb;
			NORMAL = N;
			ROUGHNESS = 1.;
		} else {
			metal = true;
		}
	} else if (material< -20.5) {
		vec2 p = object_p.xy;
		float aa = max(fwidth(p.x),fwidth(p.y))*.5;
		// Leave the original green paint alone in the wide view.
		if (aa<.019) {
			aa = max(.0005,aa);
			float fine = 1.-smoothstep(.004,.019,aa);
			float width = object_p.z;
			vec2 q = abs(p);
			float stripe;
			float flower;
			if (width<.01) {
				// One lozenge per handspan, between parallel rules.
				float repeat_x = abs(fract(p.y/.205)-.5)*.205;
				stripe = abs(q.x-.035);
				flower = q.x+.42*repeat_x;
			} else {
				bool base = width>.14;
				bool brace = width<.08;
				vec2 field = vec2(width*.31,base ? .142 : (brace ? .196 : .335));
				vec2 edge = field-q;
				float corner = min(edge.x,edge.y);
				stripe = abs(min(corner,(edge.x+edge.y-field.x*.65)*.707));
				flower = (q.x+.46*q.y)*(base ? .52 : (brace ? 1.55 : 1.));
				ALBEDO *= 1.+fine*(.26*smoothstep(-aa,aa,corner)-.49*(1.-smoothstep(.003-aa,.009+aa,abs(stripe-.011))));
			}
			float line = 1.-smoothstep(.002-aa,.005+aa,stripe);
			float diamond = 1.-smoothstep(.016-aa,.021+aa,flower);
			float seed = 1.-smoothstep(.005-aa,.009+aa,flower);
			vec3 paintwork = mix(vec3(.9,.65,.31),vec3(.57,.14,.025),seed);
			ALBEDO = mix(ALBEDO,paintwork,fine*max(line,diamond)*(.54+.42*wear));
		}
	} else if (material< -19.5) {
		// Raised cream field, a painted quirk and a four-petal stencil.
		vec2 p = object_p.xy;
		bool front = object_p.z<0.2;
		if (front) { p.y -= 0.011; }
		vec2 edge = vec2(object_p.z,front ? 0.178 : 0.16)-abs(p);
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0005,0.035);
		float fine = 1.-smoothstep(0.005,0.018,aa);
		float d = min(edge.x,edge.y);
		float groove = 1.-smoothstep(0.002-aa,0.006+aa,abs(d-0.021));
		float bevel = 1.-smoothstep(0.005-aa,0.010+aa,abs(d-0.032));
		float slope = edge.x<edge.y ? -0.31*sign(p.x) : 0.43*sign(p.y);
		ALBEDO *= (0.52+0.48*smoothstep(0.,0.046,d))*(1.+fine*(slope*bevel-0.68*groove));
		// Repeat the same stencil along the wider return panels.
		if (!front) { p.x -= 0.21*clamp(round(p.x/0.21),-1.,1.); }
		vec2 q = vec2(max(abs(p.x),abs(p.y)),min(abs(p.x),abs(p.y)));
		float leaf = abs(q.x-0.040)+1.65*q.y;
		float petals = 1.-smoothstep(0.022-aa,0.026+aa,leaf);
		float lining = 1.-smoothstep(0.001-aa,0.004+aa,abs(d-0.047));
		float heart = 1.-smoothstep(0.009-aa,0.014+aa,length(q));
		float ink = fine*(0.66+0.32*wear);
		ALBEDO = mix(ALBEDO,vec3(0.026,0.092,0.058),max(lining,petals)*ink);
		ALBEDO = mix(ALBEDO,vec3(0.48,0.12,0.024),heart*ink);
	} else if (material< -18.5) {
		vec2 p = object_p.xy;
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0006,0.028);
		if (object_p.z<0.2) {
			// A worn iron lip around the link-and-pin opening.
			vec2 q = abs(p)-vec2(0.047,0.011);
			float slot = length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-0.015;
			float lip = 1.-smoothstep(0.003-aa,0.009+aa,abs(slot-0.006));
			float rim = smoothstep(-aa,aa,slot);
			ALBEDO = mix(vec3(0.003),ALBEDO+lip*(0.11+0.08*wear-2.*p.y),rim);
			METALLIC = 0.51*rim;
			ROUGHNESS = 0.66-0.33*lip;
		} else {
			// Mirror the coach lining and two brass hex nuts about the drawbar.
			float u = abs(p.x);
			vec2 edge = vec2(0.254-abs(u-0.388),0.046-abs(p.y-0.013));
			float border = min(min(edge.x,edge.y),0.7071*(edge.x+edge.y-0.022));
			float gilt = 1.-smoothstep(0.002-aa,0.004+aa,abs(border));
			vec2 bolt = vec2(abs(u-0.405)-0.175,p.y-0.014);
			vec2 b = abs(bolt);
			float hex = max(b.x,dot(b,vec2(0.5,0.866)));
			float head = 1.-smoothstep(0.016-aa,0.019+aa,hex);
			float washer = 1.-smoothstep(0.026-aa,0.029+aa,length(b));
			float shine = max(head,gilt*(1.-smoothstep(0.005,0.017,aa)));
			ALBEDO *= (1.-0.84*washer)*(0.58+0.42*smoothstep(0.08,0.16,u));
			ALBEDO = mix(ALBEDO,vec3(0.84,0.39,0.08)*(0.82+bolt.y*12.),shine);
			METALLIC = 0.19+0.48*shine;
			ROUGHNESS = 0.51-0.24*shine;
		}
	} else if (material< -17.5) {
		// Fold five sectors of the cap badge onto one point of the star.
		vec2 p = object_p.xy;
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.57,0.01,0.35);
		float r = length(p);
		float a = abs(mod(atan(p.x,p.y+0.00001)+0.62832,1.25664)-0.62832);
		float edge = r*(cos(a)+2.75*sin(a));
		float gold = 1.-smoothstep(0.69-aa,0.69+aa,edge);
		gold = max(gold,smoothstep(0.72-aa,0.72+aa,r));
		vec3 brass = vec3(0.94,0.49,0.086)*(1.08+0.29*p.y-0.48*smoothstep(0.89,1.,r));
		ALBEDO = mix(vec3(0.009,0.028,0.04),brass,gold);
		NORMAL = normalize(N+0.18*gold*(p.x*TANGENT+p.y*BINORMAL));
		ROUGHNESS = 0.42;
		METALLIC = 0.55*gold;
	} else if (material< -16.5) {
		float h = object_p.y;
		float aa = clamp(fwidth(h)*0.5,0.0005,0.02);
		float braid = min(abs(h-0.045)-0.006,abs(h-0.062)-0.002);
		float gold = (1.-smoothstep(-aa,aa,braid))*(1.-smoothstep(0.005,0.02,aa));
		vec3 wool = paint*(0.78+0.28*wear)*(0.64+0.36*smoothstep(0.071,0.075,h));
		ALBEDO = mix(wool,vec3(0.84,0.45,0.09),gold);
		METALLIC = 0.27*gold;
		NORMAL = normalize(mix(NORMAL,N,0.8));
	} else if (material< -15.5) {
		vec2 p = object_p.xy;
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0004,0.01);
		float bevel = min(0.042-abs(p.x),0.0235-abs(p.y));
		float hole = min(length(p-vec2(0.,0.004))-0.006,max(abs(p.x)+0.13*p.y-0.0027,abs(p.y+0.005)-0.006));
		float pin = length(abs(p)-vec2(0.032,0.013));
		float bright = 1.-smoothstep(0.002-aa,0.004+aa,pin);
		ALBEDO = vec3(0.74,0.38,0.079)*(0.49+wear*0.57+bright+5.*p.y);
		ALBEDO *= (0.31+0.69*smoothstep(0.,0.005,bevel))*smoothstep(-aa,aa,hole);
		ROUGHNESS = 0.32;
		METALLIC = 0.58;
	} else if (material< -14.5) {
		vec2 p = metres;
		vec2 edge = abs(object_p.xy)-abs(p);
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0005,0.016);
		float fine = 1.-smoothstep(0.003,0.014,aa);
		float lid = p.y-0.34*object_p.y;
		float seam = object_p.z>0.5 ? 1. : abs(lid);
		float piping = min(min(edge.x,edge.y),seam);
		float corner = 1.-smoothstep(0.052-aa,0.057+aa,edge.x+edge.y);
		float tack = 1.-smoothstep(0.004-aa,0.006+aa,length(edge-vec2(0.016)));
		vec3 leather = vec3(0.088,0.031,0.012);
		vec3 trunk = mix(paint,leather,max(corner,1.-smoothstep(0.009-aa,0.013+aa,piping)));
		trunk *= 0.32+0.68*smoothstep(0.,0.006+aa,seam);
		float hardware = tack;
		if (object_p.x>0.) {
			float belt = abs(p.x)-0.684*object_p.x;
			float width = abs(belt);
			float strap = 1.-smoothstep(0.017-aa,0.019+aa,width);
			float stitch = 1.-smoothstep(0.0007-aa,0.0014+aa,abs(width-0.013));
			float thread = step(0.38,fract(p.y*112.))*stitch*fine;
			vec3 hide = vec3(0.39,0.169,0.052)*(0.66+0.34*smoothstep(0.,0.005,0.018-width))+vec3(0.45,0.31,0.15)*thread;
			trunk *= 0.42+0.58*smoothstep(0.017,0.026,width);
			trunk = mix(trunk,hide,strap);
			if (object_p.z<0.5) {
				float rim = abs(max(width-0.022,abs(lid)-0.015));
				float tongue = max(width-0.002,abs(lid+0.006)-0.012);
				hardware = max(hardware,1.-smoothstep(-aa,aa+0.001,min(rim-0.003,tongue)));
				trunk *= 0.42+0.58*smoothstep(0.,0.012,max(abs(p.x)-0.041,abs(lid)-0.024));
			}
		}
		ALBEDO = mix(trunk,vec3(0.86,0.46,0.12),hardware*fine)*(0.69+0.51*wear);
		METALLIC = hardware*fine*0.54;
		ROUGHNESS = 0.64-0.32*hardware*fine;
	} else if (material< -13.5) {
		vec2 p = object_p.xy;
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0007,0.026);
		float fine = 1.-smoothstep(0.005,0.018,aa);
		float edge = abs(object_p.z)-abs(p.x);
		float seam = p.y-0.074;
		float lid = smoothstep(-aa,aa,seam);
		// Clipped corners on a lake-red inset. The four nuts sit
		// outside the lining in dark, oil-stained washers.
		vec2 d = vec2(edge-0.036,0.066-abs(p.y+0.018));
		float border = min(min(d.x,d.y),(d.x+d.y-0.031)*0.7071);
		float panel = smoothstep(-aa,aa,border);
		float line = 1.-smoothstep(0.002-aa,0.004+aa,abs(border-0.011));
		vec2 nut = abs(d-vec2(-0.008,-0.002));
		float hex = max(nut.x,dot(nut,vec2(0.5,0.866)));
		float head = 1.-smoothstep(0.010-aa,0.013+aa,hex);
		float washer = 1.-smoothstep(0.016-aa,0.022+aa,length(nut));
		vec3 body = mix(vec3(0.042,0.046,0.051),vec3(0.21,0.014,0.012),panel);
		body *= 1.-0.76*washer*fine;
		body = mix(body,vec3(0.80,0.39,0.09),max(line,head)*fine);
		body += vec3(0.067,0.052,0.039)*lid;
		body *= 0.26+0.74*smoothstep(0.002,0.012+aa,abs(seam));
		vec2 face = vec2(p.x,-p.y-.018);
		float leaf;
		if (object_p.z>0.) {
			vec2 uv = face/vec2(.286,.0834)+.5;
			leaf = texture(rolled,clamp(uv,.001,.999)).r;
		} else {
			vec2 q = abs(face);
			float star = min(.33*max(q.x,q.y)+min(q.x,q.y)-.014,
				max(q.x,q.y)+.33*abs(q.x-q.y)-.022);
			leaf = 1.-smoothstep(-aa,aa,min(star,abs(q.x+q.y-.042)-.002));
		}
		leaf *= panel*fine;
		body = mix(body,vec3(1.,.61,.165),leaf);
		body *= .66+.34*smoothstep(0.,.023,border);
		NORMAL = normalize(mix(N,NORMAL,.1));
		ALBEDO = body*(.78+.48*wear);
		EMISSION = vec3(.36,.186,.047)*leaf;
		METALLIC = 0.32+0.34*lid;
		ROUGHNESS = 0.45-0.14*panel;
	} else if (material< -13.125) {
		vec3 plate = texture(dial,object_p.xy).rgb;
		float brass = smoothstep(.07,.38,plate.g);
		ALBEDO = plate*(.8+.39*wear);
		NORMAL = normalize(mix(N,NORMAL,.15));
		METALLIC = .36*brass;
		ROUGHNESS = .37-.11*brass;
	} else if (material< -12.5) {
		// Coach lining around the varnished cab sides and enamel number.
		vec2 p = object_p.xy;
		vec2 d = abs(p);
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.5,0.0007,0.018);
		float border = min(0.464-d.x,0.184-d.y);
		border = min(border,(0.598-d.x-d.y)*0.707);
		float fine = 1.-smoothstep(0.006,0.017,aa);
		float lines = min(abs(border),abs(border-0.017)*1.9);
		float gilt = 1.-smoothstep(0.002-aa,0.004+aa,lines);
		vec2 plate = abs(p-vec2(0.03,0.104))-vec2(0.19,0.088);
		float shadow = smoothstep(0.,0.043,length(max(plate,vec2(0.))));
		float nail = length(d-vec2(0.457,0.174));
		gilt = max(gilt,1.-smoothstep(0.006-aa,0.009+aa,nail));
		ALBEDO = mix(ALBEDO,vec3(0.87,0.47,0.125)*(0.58+wear),gilt*fine);
		ALBEDO *= (0.48+0.52*shadow)*(0.8+0.2*smoothstep(0.,0.016,border));
		ROUGHNESS = 0.47-0.15*gilt;
	} else if (material< -11.5) {
		float x = object_p.x;
		float y = object_p.y;
		float pitch = (x+1.4)/0.52;
		float band = abs(pitch-clamp(round(pitch),0.,3.))*0.52;
		float aa = clamp(max(fwidth(x),fwidth(y))*0.5,0.0008,0.024);
		float fine = 1.-smoothstep(0.006,0.023,aa);
		// Darken the seam beneath each brass strap. The forward
		// smokebox has a graphite finish and two rings of rivets.
		float smoke = 1.-smoothstep(-0.90,-0.86,x);
		float seat = smoothstep(0.016,0.057,band);
		vec3 shell = mix(vec3(0.025,0.041,0.047),vec3(0.054,0.049,0.044),smoke);
		shell *= (0.63+wear*0.72)*(0.58+0.42*seat);
		shell *= 1.-0.53*smoothstep(0.22,0.42,y)*smoke;
		// Below the existing detail cutoff only graphite, seat shading
		// and rolled grain contribute. Keep derivatives above the branch.
		float stain = 0.;
		paint = shell;
		if (fine>0.) {
			float bead = 1.-smoothstep(0.002-aa,0.004+aa,abs(band-0.036));
			float ring = min(abs(x+1.475),abs(x+0.946));
			vec2 stud = vec2(ring,(fract(object_p.z*32.+0.5)-0.5)*0.0844);
			float r = length(stud);
			float bolt = 1.-smoothstep(0.010-aa,0.014+aa,r);
			// One hexagonal washout plug per panel on each side.
			vec2 q = vec2(x+1.14-0.52*clamp(round(pitch-0.5),0.,2.),y+0.055);
			vec2 h = abs(q);
			float hex = max(h.x,dot(h,vec2(0.5,0.866)));
			float plug = 1.-smoothstep(0.021-aa,0.024+aa,hex);
			float collar = 1.-smoothstep(0.031-aa,0.036+aa,length(h));
			float brass = max(plug,bead*0.67)*fine;
			shell *= 1.-0.68*collar*fine;
			shell *= 1.-0.69*(1.-smoothstep(0.014,0.025,r))*fine;
			shell += vec3(0.125,0.092,0.067)*bolt*fine*(1.+clamp(y*0.7,-0.3,0.3));
			paint = mix(shell,vec3(0.67,0.325,0.074)*(0.75+0.25*wear),brass);
			// Water streaks run down from washout plugs. Keep brass and
			// narrow painted lines clean, even at the smokebox end.
			float drip = (1.-smoothstep(.005,.032,abs(q.x+.009*(wear-.5))))
				*smoothstep(.02,.06,-q.y)*(1.-smoothstep(.09,.29,-q.y));
			float oxide = smoothstep(.49,.93,surface.a)*(.23+.51*smoke);
			stain = (oxide+.48*drip)*(1.-brass)*fine;
			float rule = (1.-smoothstep(.001-aa,.002+aa,abs(band-.049)))*fine*(1.-smoke);
			paint = mix(paint,vec3(.102,.041,.014),stain);
			paint += vec3(.26,.126,.034)*rule;
		}
		wear = clamp(wear+.12*seat-.3*stain,.08,.96);
		ALBEDO = paint*(0.68+0.44*wear);
	} else if (material< -10.5) {
		// Milk glass set into a japanned case with a clipped brass bezel.
		vec2 p = object_p.xy;
		vec2 q = abs(p);
		float aa = clamp(max(fwidth(p.x),fwidth(p.y))*0.55,0.003,0.14);
		float fine = 1.-smoothstep(0.035,0.12,aa);
		float edge = max(max(q.x,q.y*1.16),(q.x+q.y)*0.626);
		float bead = 1.-smoothstep(0.012-aa,0.016+aa,abs(edge-0.366));
		float studs = 1.-smoothstep(0.022-aa,0.026+aa,length(q-vec2(0.395,0.35)));
		float posts = smoothstep(0.439-aa,0.45+aa,q.x);
		float brass = max(posts,max(studs,bead)*fine);
		float face = 1.-smoothstep(0.317-aa,0.327+aa,edge);
		float crossbar = max(q.x-0.192,abs(p.y-0.153)-0.039);
		float stroke = max(abs(p.x-0.595*p.y-0.038)-0.043,abs(p.y+0.017)-0.18);
		float glass = (1.-smoothstep(-aa,aa,min(crossbar,stroke)))*fine;
		ALBEDO = mix(paint*1.4,vec3(0.145,0.016,0.009),face);
		ALBEDO = mix(ALBEDO,vec3(0.76,0.39,0.093)*(0.58+wear),brass);
		ALBEDO = mix(ALBEDO,vec3(0.97,0.8,0.54),glass);
		EMISSION = vec3(1.,0.58,0.19)*(glass*1.12+0.033*face);
		METALLIC = 0.28+0.39*brass;
		ROUGHNESS = 0.32;
	} else if (material< -9.5) {
		vec2 q = object_p.xy;
		vec2 aa = clamp(fwidth(q)*0.5,vec2(0.004),vec2(0.22));
		float rim = max(abs(fract(q.x)-0.5),abs(q.y-0.085)*1.54);
		float blur = max(aa.x,aa.y*1.54);
		float pane = 1.-smoothstep(0.374-blur,0.395+blur,rim);
		float bead = 1.-smoothstep(0.006-blur,0.023+blur,abs(rim-0.42));
		float bar = 1.-smoothstep(0.006-aa.x,0.017+aa.x,abs(fract(q.x)-0.5));
		float glass = pane*(1.-bar);
		vec3 sky = mix(vec3(0.036,0.075,0.072),vec3(0.11,0.28,0.36),smoothstep(-0.16,0.21,q.y));
		ALBEDO = mix(mix(ALBEDO,vec3(0.82,0.44,0.12),bead),sky*(1.-dusk),glass);
		EMISSION = vec3(1.,0.45,0.115)*glass*dusk*(1.1-0.54*rim);
		ROUGHNESS = 0.68-0.43*glass;
	} else if (material< -7.5) {
		vec3 glaze = pow(texture(signs,object_p.xy).rgb,vec3(2.2));
		ALBEDO = (material< -8.5 ? vec3(0.058,0.026,0.016)+glaze*0.067 : glaze)*(0.89+wear*0.23);
		ROUGHNESS = material< -8.5 ? 0.82 : 0.28;
	} else if (material< -6.5) {
		// Vertical tongue-and-groove boards, pitched four to each window.
		float board = object_p.x/0.095;
		float aa = max(fwidth(board)*0.5,0.004);
		float fade = 1.-smoothstep(0.12,0.5,aa);
		float seam = fract(board+0.5)-0.5;
		float joint = 1.-smoothstep(0.012-aa,0.031+aa,abs(seam));
		float lip = 1.-smoothstep(0.008-aa,0.022+aa,abs(seam-0.047));
		if (object_p.z!=0.) {
			vec2 mark = vec2((object_p.x-1.105)*object_p.z,1.035-object_p.y);
			float ink = texture(signs,mark/vec2(0.706,0.176)+0.5).a;
			ALBEDO = mix(ALBEDO,vec3(0.91,0.73,0.43),ink*(0.66+0.32*wear));
		}
		ALBEDO *= 1.+fade*(0.30*lip-0.69*joint+0.085*sin(floor(board)*4.23));
	} else if (material< -5.5) {
		ALBEDO = pow(texture(signs,object_p.xy).rgb,vec3(2.2))*(0.82+wear*0.36);
		ROUGHNESS = 0.56;
	} else if (material< -4.5) {
		// The earned paintings sit just inside these three panel frames.
		float x = object_p.x;
		float y = object_p.y;
		float aa = clamp(0.5*max(fwidth(x),fwidth(y)),0.0008,0.046);
		float fade = 1.-smoothstep(0.009,0.039,aa);
		bool upper = y>1.17;
		bool outside = object_p.z>0.;
		float pitch = outside ? 0.76 : 0.54;
		float center = outside ? 0.38 : 0.749;
		vec2 q = vec2(x-center-clamp(round((x-center)/pitch),-1.,1.)*pitch,y-1.035);
		vec2 half_size = vec2(pitch*0.5-0.019,0.105);
		if (!outside && x< -0.061) {
			q.x = x+0.4305;
			half_size.x = 0.3505;
		}
		if (upper) {
			q = vec2(x-(clamp(floor(x/0.38),outside ? -4. : -2.,3.)+0.5)*0.38,y-1.48);
			half_size = vec2(0.155,0.245);
		}
		vec2 edge = abs(q)-half_size;
		float rim = max(edge.x,edge.y);
		float joint = 1.-smoothstep(0.001-aa,0.006+aa,abs(rim-0.009));
		float bead = 1.-smoothstep(0.003-aa,0.007+aa,abs(rim));
		float light = edge.x>edge.y ? -sign(q.x) : sign(q.y);
		float inset = 1.-smoothstep(-0.009-aa,0.003+aa,rim);
		vec3 varnish = ALBEDO*mix(vec3(1.),vec3(0.72,0.51,0.41),inset);
		varnish *= (1.-joint*0.69)*(1.+bead*light*0.53);
		float stripe = abs(rim+(upper ? 0.010 : 0.018));
		if (!upper) {
			// Clipped corners and a pair of gold lozenges.
			stripe = abs(max(rim+0.018,edge.x+edge.y+0.068));
			float diamond = abs(edge.x+0.072)*0.59+abs(q.y);
			stripe = min(stripe,max(0.,diamond-0.019));
		}
		float leaf = 1.-smoothstep(0.002-aa,0.005+aa,stripe);
		ALBEDO = mix(ALBEDO,mix(varnish,vec3(0.98,0.57,0.14)*(0.63+wear*0.6),leaf),fade);
		ROUGHNESS = mix(0.68,0.33,leaf*fade);
	} else if (material< -3.5) {
		// Sixteen divisions on the enamel float scale, four per quarter.
		vec2 p = object_p.xy;
		float y = p.y*1.53/1.32*16.;
		float tick = abs(y-round(y));
		float aa = clamp(fwidth(y)*0.5,0.01,0.46);
		float width = mod(round(y),4.)==0. ? 0.36 : 0.19;
		float ink = (1.-smoothstep(0.06-aa,0.09+aa,tick))*step(abs(p.x),width);
		vec3 enamel = mix(vec3(0.98,0.83,0.49),vec3(0.023,0.034,0.029),ink);
		ALBEDO = mix(enamel*(0.67+wear*0.44),paint,smoothstep(0.38,0.45,abs(p.x)));
		ROUGHNESS = 0.49;
	} else if (material< -2.5) {
		// Distance from the center of a dyed stripe, in stripe widths.
		// Fade to the average dye below pixel scale to avoid shimmer.
		float d = abs(fract(object_p.x*0.5+0.25)*2.-1.);
		float width = fwidth(object_p.x);
		float aa = clamp(width*0.5,0.002,0.5);
		float ivory = smoothstep(0.5-aa,0.5+aa,d);
		float fold = 1.-smoothstep(0.,0.033+aa,abs(d-0.5));
		float fade = smoothstep(0.45,1.4,width);
		vec3 cloth = mix(paint,vec3(1.,0.77,0.41),mix(ivory,0.5,fade));
		// A scallop follows each panel of the valance. Use the same dye
		// boundary on the roof and drop so the seam meets the high point.
		float height = object_p.z;
		float pixel = max(width,fwidth(height));
		if (height<1.5) {
			float x = min(d,1.-d);
			float edge = height-0.14-1.12*x*x;
			float feather = clamp(pixel*0.55,0.005,0.2);
			float braid = 1.-smoothstep(0.035-feather,0.035+feather,abs(edge));
			float diamond = 1.-smoothstep(0.12-feather,0.12+feather,x+abs(height-0.54)*0.78);
			float detail = 1.-smoothstep(0.09,0.32,pixel);
			vec3 thread = mix(vec3(1.,0.75,0.34),paint*0.72,ivory);
			cloth = mix(cloth,thread,max(braid,diamond)*detail);
			cloth *= 1.-0.35*(1.-smoothstep(0.01,0.11,height));
		}
		ALBEDO = cloth*(0.32+0.75*wear)*(1.-0.14*fold*(1.-fade));
	} else if (material< -1.5) {
		vec2 cell = object_p.xy;
		vec2 footprint = fwidth(cell);
		cell.x += 0.5*mod(floor(cell.y),2.);
		vec2 edge = abs(fract(cell)-0.5);
		vec2 aa = clamp(footprint*0.5,vec2(0.005),vec2(0.48));
		vec2 joint = smoothstep(vec2(0.47,0.44)-aa,vec2(0.49,0.47)+aa,edge);
		float fired = fract(dot(floor(cell),vec2(0.63,0.37)));
		vec3 brick = ALBEDO*(0.81+0.47*fired);
		vec3 mortar = vec3(0.34,0.245,0.175)*(0.42+wear);
		float fade = smoothstep(0.3,1.,max(footprint.x,footprint.y));
		ALBEDO = mix(mix(brick,mortar,max(joint.x,joint.y)),ALBEDO*1.08,fade);
		ALBEDO *= 1.-0.54*smoothstep(11.,14.,cell.y);
	} else if (material<0.) {
		// Let the streaks accelerate into the hatch and break into white
		// flecks near impact. The phase wraps around the cylinder seam.
		float down = sqrt(.09+metres.y)-.3;
		float az = metres.x*6.283185;
		float wave = down*32.-TIME*38.;
		float ripple = sin(az*3.+wave)+.48*sin(az*7.-wave*1.61);
		float highlight = smoothstep(.77,1.32,ripple);
		float rim = pow(1.-clamp(dot(N,VIEW),0.,1.),2.);
		float band = .5+.5*sin(az*4.+ripple*.8);
		float foam = smoothstep(.22,.48,-object_p.y)*(.55+.45*sin(az*6.+wave*2.));
		float sky = clamp(.15+band*.38+rim*.52+highlight*.32+foam*.38,0.,1.);
		NORMAL = N;
		ALBEDO = mix(vec3(.016,.048,.053),vec3(.62,.79,.81),sky*sky);
		EMISSION = vec3(.28,.40,.48)*(sky*sky+highlight*.18);
		ROUGHNESS = .19;
	}
	if (metal) {
		vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float band = pow(max(0.0,1.0-abs(r.y-0.46)),6.0);
		float sheen = 0.13+band*0.68+0.13*max(0.,r.y);
		float grazing = pow(1.0-max(0.,dot(N,VIEW)),3.0);
		METALLIC = 0.63;
		ROUGHNESS = clamp(0.63-0.43*wear,0.2,0.54);
		if (jacket) {
			// A dark horizon separating the warm ballast and blue sky.
			vec3 reflected = mix(vec3(.026,.012,.004),vec3(.011,.021,.032),smoothstep(-.22,.28,r.y));
			float horizon = smoothstep(.018,.23,abs(r.y+.09));
			ALBEDO = ALBEDO*1.54 + (paint+.07)*(sheen+grazing*.34);
			EMISSION = reflected*horizon*(.25+.71*wear)+vec3(.078,.082,.094)*band*wear;
		} else {
			// Tint the broad sky reflection with this face's paint and local light.
			ALBEDO = ALBEDO*1.35 + (0.16+paint)*(sheen+grazing*0.22);
			EMISSION = (vec3(0.098,0.099,0.107)+paint*0.2) * band * wear;
		}
	}
}
