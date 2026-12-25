shader_type canvas_item;

uniform float aspect = 2.0;
uniform vec2 size = vec2(0.3);
uniform float speed = 0.7;
uniform float ySpread = 1.6;
uniform int numBlocks : hint_range(0, 128) = 70;
uniform float basePulse = 0.33;
uniform vec4 color1 : source_color = vec4(0.0, 0.3, 0.6, 1.0);
uniform vec4 color2 : source_color = vec4(0.6, 0.0, 0.3, 1.0);

const int MAX_BLOCKS = 128;

float rand(float x) {
	return fract(sin(x) * 4358.5453123);
}

float rand2(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5357);
}

float pulseColor() {
	float myPulse = basePulse + sin(TIME) * 0.1;
	return min(myPulse, 1.0);
}

float box(vec2 p, vec2 b, float r) {
	return length(max(abs(p) - b, 0.0)) - r;
}

void fragment() {
	float pulse = pulseColor();

	vec2 uv = UV - 0.5;
	vec4 baseColor = uv.x > 0.0 ? color1 : color2;

	vec3 col = pulse * baseColor.rgb * 0.5 * (0.9 - cos(uv.x * 8.0));
	vec2 p_uv = vec2(uv.x * aspect, uv.y);

	int count = clamp(numBlocks, 0, MAX_BLOCKS);
	for (int i = 0; i < MAX_BLOCKS; i++) {
		if (i >= count) {
			break;
		}

		float z = 1.0 - 0.7 * rand(float(i) * 1.4333);
		float tickTime = TIME * z * speed + float(i) * 1.23753;
		float tick = floor(tickTime);

		float side = uv.x >= 0.0 ? 1.0 : -1.0;
		float rx = rand(tick) - 0.5;
		float pos_x = 0.6 * aspect * rx;
		pos_x += 0.24 * (pos_x >= 0.0 ? 1.0 : -1.0);
		if (abs(pos_x) < 0.1) {
			pos_x += 1.0;
		}

		vec2 pos = vec2(pos_x, side * ySpread * (0.5 - fract(tickTime)));

		float b = box(p_uv - pos, size, 0.01);
		float dust = z * smoothstep(0.22, 0.0, b) * pulse * 0.5;
		float block = 0.2 * z * smoothstep(0.002, 0.0, b);
		float shine = 0.6 * z * pulse * (1.0 - smoothstep(-0.002, 0.007, b));
		col += dust * baseColor.rgb + vec3(block * z + shine);
	}

	col = max(col - rand2(uv) * 0.04, 0.0);
	float alpha = mix(color2.a, color1.a, step(0.0, uv.x));
	COLOR = vec4(col, alpha);
}
