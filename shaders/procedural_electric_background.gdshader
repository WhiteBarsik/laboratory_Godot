/*
	Procedural Electric Background Shader by Yui Kinomoto @arlez80
	MIT License
*/
shader_type spatial;

	uniform vec4 background_color : source_color = vec4(0.05, 0.07, 0.11, 1.0);
	uniform vec4 line_color : source_color = vec4(0.0, 0.75, 0.95, 1.0);
	uniform float line_freq = 4.5;
	uniform float height = 0.55;
	uniform float speed = 0.8;
	uniform vec2 scale = vec2(0.25, 2.2);

	varying vec3 world_pos;

	void vertex() {
		world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}

	void fragment() {
		// Используем мировые координаты вдоль периметра стен, чтобы не было растяжений
		float wall_u = world_pos.x + world_pos.z;
		vec2 uv = vec2(wall_u, world_pos.y) * scale;

		float shift = cos(floor(uv.y));
		uv.x += shift;

		float freq = clamp(cos(uv.x * line_freq) * 3.0, 0.0, 1.0) * height;
		float line = 1.0 - clamp(abs(freq - mod(uv.y, 1.0)) * 11.0, 0.0, 1.0);
		float pulse = line * mod(uv.x - TIME * speed * abs(shift), 1.0);

		// Четкая неоновая окантовка стыка двух стен (угол X=8.0, Z=-11.0) и верхнего бортика
		float corner_x = smoothstep(7.85, 8.0, abs(world_pos.x));
		float corner_z = smoothstep(10.85, 11.0, abs(world_pos.z));
		float edge_glow = max(corner_x * corner_z, smoothstep(4.2, 4.35, world_pos.y));

		vec3 final_lines = line_color.rgb * pulse;

		ALBEDO = background_color.rgb;
		EMISSION = final_lines * 0.85 + line_color.rgb * edge_glow * 0.9;
		METALLIC = 0.7;
		ROUGHNESS = 0.35;
	}