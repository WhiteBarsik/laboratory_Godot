shader_type canvas_item;
render_mode blend_add;

uniform sampler2D noise : repeat_enable;
uniform sampler2D noise2 : repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.3, 0.7, 1.0, 1.0);
uniform float brightness : hint_range(0.0, 5.0) = 2.5;
uniform float time_scale : hint_range(0.0, 3.0) = 1.0;

void fragment() {
	vec2 cc_uv = UV - vec2(0.5);
	// Бесшовный угол от 0.0 до 1.0
	float angle = atan(cc_uv.y, cc_uv.x) / TAU + 0.5;
	float p = length(cc_uv);
	vec2 uv = vec2(p * 2.0, angle);

	float time = TIME * time_scale;
	vec4 base_col = COLOR * tint_color;
	vec4 out_col = vec4(0.0);

	for (int i = 1; i <= 5; i++) {
		float fi = float(i);
		float intensive = 0.1 + 0.07 * fi;
		float spd1 = 0.35 * (0.5 + fract(sin(fi * 55.0)));
		vec2 offset = (texture(noise, vec2(time * spd1, angle)).rg - vec2(0.5)) * intensive;

		vec2 uuv = uv + offset;
		float dist = max(abs(uuv.x - 0.5), 0.005); // защита от деления на 0
		float rand_speed = 0.2 + 0.05 * fract(cos(fi * 1144.0));

		// Сдвиг только по X (радиусу), чтобы не ломать бесшовность угла по Y
		float n_val1 = texture(noise2, uv + vec2(time * rand_speed, 0.0)).r;
		float n_val2 = texture(noise2, uuv + vec2(time, 0.0)).r;

		float gone = smoothstep(0.1 + 0.05 * (fi - 0.5), 1.0, n_val1);
		out_col += gone * base_col / dist * 0.01 * n_val2;
	}

	float ring_mask = smoothstep(1.0, -2.0, abs(uv.x - 0.5) * 2.0);
	float noise_mask = texture(noise2, uv).r;
	// Плавное затухание к краям квадрата, чтобы кольцо не обрезалось
	float edge_fade = 1.0 - smoothstep(0.42, 0.5, p);

	out_col += base_col * ring_mask * noise_mask * brightness;
	COLOR = out_col * edge_fade;
}
