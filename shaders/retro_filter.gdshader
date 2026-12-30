shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int mode = 0;
uniform float time_sec = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 barrel(vec2 uv, float amount) {
	vec2 centred = uv * 2.0 - 1.0;
	float r2 = dot(centred, centred);
	centred *= 1.0 + amount * r2;
	return centred * 0.5 + 0.5;
}

float bayer(vec2 pixel) {
	int x = int(mod(pixel.x, 4.0));
	int y = int(mod(pixel.y, 4.0));
	int index = x + y * 4;
	int table[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(table[index]) / 16.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 colour = texture(screen_tex, uv).rgb;

	if (mode == 1) {
		uv = barrel(uv, 0.08);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			COLOR = vec4(0.0, 0.0, 0.0, 1.0);
		} else {
			colour = texture(screen_tex, uv).rgb;
			float scan = 0.74 + 0.26 * sin(uv.y * 720.0 * 3.14159);
			float mask = 0.86 + 0.14 * sin(uv.x * 1280.0 * 3.14159);
			colour *= scan * mask;
			vec2 vig = uv * (1.0 - uv);
			float vignette = clamp(pow(vig.x * vig.y * 18.0, 0.18), 0.0, 1.0);
			colour *= vignette;
			colour += colour * 0.08;
			COLOR = vec4(colour, 1.0);
		}
	} else if (mode == 2) {
		float wobble = sin(uv.y * 42.0 + time_sec * 7.0) * 0.0018;
		wobble += sin(time_sec * 1.7) * 0.0008;
		float split = 0.0024;
		colour.r = texture(screen_tex, uv + vec2(split + wobble, 0.0)).r;
		colour.g = texture(screen_tex, uv + vec2(wobble, 0.0)).g;
		colour.b = texture(screen_tex, uv - vec2(split - wobble, 0.0)).b;
		float noise = hash(uv * vec2(640.0, 360.0) + time_sec * 12.0);
		colour += (noise - 0.5) * 0.045;
		float track = smoothstep(0.0, 0.08, abs(fract(uv.y * 1.5 + time_sec * 0.15) - 0.5));
		colour *= 0.96 + 0.04 * track;
		colour = mix(colour, vec3(dot(colour, vec3(0.30, 0.50, 0.20))), 0.12);
		COLOR = vec4(colour, 1.0);
	} else if (mode == 3) {
		vec2 cells = vec2(320.0, 180.0);
		vec2 pixel = floor(uv * cells);
		vec2 sample_uv = (pixel + 0.5) / cells;
		colour = texture(screen_tex, sample_uv).rgb;
		float dither = bayer(pixel) - 0.5;
		colour += dither * 0.08;
		colour = floor(colour * 5.0 + 0.5) / 5.0;
		COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
	} else {
		COLOR = vec4(colour, 1.0);
	}
}
