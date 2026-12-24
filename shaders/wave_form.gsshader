shader_type canvas_item;

uniform int lines : hint_range(1, 512) = 80;
uniform float amplitude : hint_range(0.0, 1.0) = 0.9;
uniform float frequency : hint_range(0.0, 0.5) = 0.1;
uniform float intensity : hint_range(0.0, 1.0) = 0.75;
uniform float line_sharpness : hint_range(0.0, 1.0) = 0.5;
uniform float line_size : hint_range(0.0, 1.0) = 0.8;
uniform float fade : hint_range(0.0, 0.5) = 0.1;
uniform float rest_size : hint_range(-2.0, 2.0) = -0.2;
uniform float edge : hint_range(0.0, 0.5) = 0.05;
uniform float speed = 0.5;
uniform vec4 color : source_color = vec4(0.8, 0.25, 0.5, 1.0);
uniform bool dot_matrix = false;
uniform int dot_matrix_size : hint_range(1, 512) = 80;

uniform bool speech_sim = true;
uniform float speech_intensity : hint_range(0.0, 2.0) = 0.8;
uniform float progress : hint_range(0.0, 1.0) = 1.0;

float random(vec2 uv) {
	return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

float noise(vec2 uv) {
	vec2 uv_index = floor(uv);
	vec2 uv_fract = fract(uv);

	float a = random(uv_index);
	float b = random(uv_index + vec2(1.0, 0.0));
	float c = random(uv_index + vec2(0.0, 1.0));
	float d = random(uv_index + vec2(1.0, 1.0));

	vec2 blur = smoothstep(0.0, 1.0, uv_fract);

	return mix(a, b, blur.x) +
			(c - a) * blur.y * (1.0 - blur.x) +
			(d - b) * blur.x * blur.y;
}

float fbm(vec2 uv) {
	float amp = 0.5;
	float freq = 4.0;
	float value = 0.0;

	for (int i = 0; i < 4; i++) {
		value += amp * noise(freq * uv - 0.5);
		amp *= 0.6;
		freq *= 2.0;
	}
	return value;
}

void fragment() {
	float time = TIME;
	float f_columns = float(lines);
	float col_x = round(UV.x * f_columns) / f_columns;

	float cutoff = smoothstep(0.0, edge, col_x);
	cutoff *= 1.0 - smoothstep(1.0 - edge, 1.0, col_x);

	float ss = 1.0;
	if (speech_sim) {
		ss = fbm(vec2(1.0, time * speed * 1.3) * speech_intensity) * 1.5;
	}

	float n = fbm(vec2(round(UV.x * f_columns) * frequency, time * speed)) * ss * progress;
	n *= cutoff;

	float wave = smoothstep(1.0 - intensity, 1.0, n) * amplitude;
	wave += rest_size * 0.2;

	float line = abs(sin((f_columns * PI * UV.x) + PI * 0.5));
	line = smoothstep(1.0 - line_size, (1.0 - line_size) + (1.0 - line_sharpness), line);

	if (dot_matrix) {
		float dm = abs(sin((float(dot_matrix_size) * PI * UV.y) + PI * 0.5));
		dm = smoothstep(1.0 - line_size, (1.0 - line_size) + (1.0 - line_sharpness), dm);
		line *= dm;
	}

	float mask = 1.0 - smoothstep(wave, wave + fade, abs(UV.y - 0.5) * 2.0);
	line *= mask;

	COLOR = vec4(color.rgb, line * color.a);
}
