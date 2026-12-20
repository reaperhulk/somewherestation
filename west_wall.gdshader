shader_type spatial;

uniform sampler2D posters : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 phrase = vec2(0.);

void fragment() {
	vec3 ink = texture(posters, UV).rgb;
	ALBEDO = ink;
	ROUGHNESS = 0.94;
	if (phrase.y > 0.) {
		// The lower 96 pixels of either edition carry the gift slip.
		float slip = step(0.8125, fract(UV.y * 2.));
		float job = floor(UV.x * 3.) + slip * 3.;
		float glow = (phrase.x == job || phrase.x == 6.) ? phrase.y : 0.;
		ALBEDO *= 1. - 0.38 * (phrase.y - glow);
		EMISSION = vec3(1., 0.69, 0.31) * (0.019 + ink * 0.36) * glow;
	}
}
