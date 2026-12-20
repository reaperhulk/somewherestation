// A distant, wraparound painted sky. The three channels encode depth,
// sunlit rock and cloud density, so day and sunset share one sample.
vec3 painted_sky(vec3 ray) {
	float u = atan(ray.x,ray.z) * 0.15915494 + 0.5;
	vec3 map = textureLod(horizon,vec2(u,clamp(0.55-ray.y*1.68,0.01,0.99)),0.).rgb;
	float west = pow(max(0.,dot(ray,vec3(0.819,0.03,-0.573))),5.);
	float height = smoothstep(-0.015,0.244,ray.y);
	vec3 low = mix(vec3(1.01,0.605,0.305),vec3(0.53,0.111,0.080),dusk);
	vec3 high = mix(vec3(0.141,0.30,0.55),vec3(0.026,0.027,0.126),dusk);
	vec3 sky = mix(low,high,height);
	sky += west*(1.-height)*vec3(0.33,0.125,0.045);
	vec3 silk = mix(vec3(1.08,0.842,0.62),vec3(0.347,0.072,0.132),dusk);
	sky = mix(sky,silk,map.b*(0.55+west*0.25)*smoothstep(0.,0.112,ray.y));
	vec3 ridge = mix(vec3(0.373,0.196,0.142),vec3(0.048,0.024,0.067),dusk);
	ridge += map.g*mix(vec3(0.54,0.23,0.083),vec3(0.096,0.026,0.028),dusk);
	ridge *= 1.22-0.72*map.r;
	return mix(sky,ridge,smoothstep(0.,0.36,map.r));
}
