shader_type canvas_item;
render_mode blend_add;

group_uniforms Textures;
uniform sampler2D noise : repeat_enable;
uniform sampler2D noise2 : repeat_enable;
uniform float angular_repeats : hint_range(1.0, 6.0, 1.0) = 2.0;

group_uniforms Colors;
uniform vec4 arc_color : source_color = vec4(0.4, 0.85, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform float core_threshold : hint_range(0.5, 6.0, 0.05) = 1.8;
uniform float core_softness : hint_range(0.1, 4.0, 0.05) = 1.2;
uniform vec4 glow_color : source_color = vec4(0.15, 0.45, 1.0, 1.0);
uniform float arc_brightness : hint_range(0.0, 5.0, 0.05) = 1.0;
uniform float glow_brightness : hint_range(0.0, 8.0, 0.05) = 2.5;
uniform float tint_with_node_color : hint_range(0.0, 1.0, 0.01) = 0.0;

group_uniforms Shape;
uniform float ring_radius : hint_range(0.05, 0.5, 0.005) = 0.25;
uniform float ring_thickness : hint_range(0.001, 0.05, 0.001) = 0.01;
uniform float min_distance : hint_range(0.001, 0.05, 0.001) = 0.005;
uniform float glow_width : hint_range(0.05, 1.0, 0.01) = 0.5;

group_uniforms Arcs;
uniform int arc_count : hint_range(1, 8, 1) = 5;
uniform float warp_base : hint_range(0.0, 0.5, 0.01) = 0.1;
uniform float warp_step : hint_range(0.0, 0.3, 0.01) = 0.07;
uniform float fade_threshold : hint_range(0.0, 0.9, 0.01) = 0.1;
uniform float fade_step : hint_range(0.0, 0.3, 0.01) = 0.05;

group_uniforms Animation;
uniform float time_scale : hint_range(-5.0, 5.0, 0.05) = 1.0;
uniform float warp_speed : hint_range(0.0, 2.0, 0.01) = 0.35;
uniform float fade_speed : hint_range(0.0, 2.0, 0.01) = 0.2;
uniform float detail_speed : hint_range(0.0, 3.0, 0.01) = 1.0;
group_uniforms;

vec4 sample_angle_seamless(sampler2D tex, float u, float a_wrapped, float repeats) {
	float v = a_wrapped * repeats;
	vec4 a = textureLod(tex, vec2(u, v), 0.0);
	vec4 b = textureLod(tex, vec2(u, v + 0.5), 0.0);
	float v_blend = smoothstep(0.85, 1.0, a_wrapped) + (1.0 - smoothstep(0.0, 0.15, a_wrapped));
	return mix(a, b, clamp(v_blend * 0.5, 0.0, 1.0));
}

vec4 sample_polar_seamless(sampler2D tex, float radial, float norm_angle, float repeats) {
	float a_wrapped = fract(norm_angle);
	float u = fract(radial);
	// Двойная выборка со сдвигом на 0.5 по U прячет переход через границу 0.0 / 1.0
	vec4 u_a = sample_angle_seamless(tex, u, a_wrapped, repeats);
	vec4 u_b = sample_angle_seamless(tex, fract(u + 0.5), a_wrapped, repeats);
	float u_blend = 0.5 - 0.5 * cos(u * TAU);
	return mix(u_b, u_a, u_blend);
}

void fragment() {
	vec2 cc_uv = UV - vec2(0.5);
	float norm_angle = (atan(cc_uv.y, cc_uv.x) + PI) / TAU;
	float p = length(cc_uv);
	float radial_uv = p * 2.0;
	float target_radial = ring_radius * 2.0;

	float time = TIME * time_scale;
	vec4 node_tint = mix(vec4(1.0), COLOR, tint_with_node_color);
	vec4 final_arc = vec4(0.0);

	for (int i = 1; i <= 8; i++) {
		if (i > arc_count) {
			break;
		}
		float fi = float(i);
		float intensive = warp_base + warp_step * fi;

		float warp_rate = warp_speed * (0.5 + fract(sin(fi * 55.0)));
		vec2 noise_sample = sample_polar_seamless(noise, time * warp_rate, norm_angle, 1.0).rg;
		vec2 offset = (noise_sample - vec2(0.5)) * intensive;

		float warped_radial = radial_uv + offset.x;
		float dist = max(abs(warped_radial - target_radial), min_distance);

		float rand_speed = fade_speed + 0.05 * fract(cos(fi * 1144.0));
		float n2_gone = sample_polar_seamless(noise2, radial_uv + time * rand_speed, norm_angle, angular_repeats).r;
		float gone = smoothstep(fade_threshold + fade_step * (fi - 0.5), 1.0, n2_gone);

		float detail_angle = fract(norm_angle + offset.y * 0.25);
		float n2_detail = sample_polar_seamless(
			noise2,
			warped_radial + time * detail_speed,
			detail_angle,
			angular_repeats
		).r;
		final_arc += gone * (ring_thickness / dist) * n2_detail;
	}

	float base_noise = sample_polar_seamless(noise2, radial_uv, norm_angle, angular_repeats).r;
	float halo_mask = smoothstep(glow_width, -glow_width * 2.0, abs(radial_uv - target_radial) * 2.0);
	vec4 light = glow_color * halo_mask * base_noise * glow_brightness;

	// Ограничиваем вклад внешних дуг, чтобы они не выжигали все каналы в белый, и красим ядро в core_color
	vec4 arc_intensity = final_arc * arc_brightness;
	float core_mask = smoothstep(core_threshold, core_threshold + core_softness, arc_intensity.r);
	vec4 tinted_arc_col = mix(arc_color, core_color, core_mask);
	vec4 arcs = tinted_arc_col * min(arc_intensity, vec4(1.0 + core_mask));

	COLOR = (arcs + light) * node_tint;
}
