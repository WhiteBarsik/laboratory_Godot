shader_type canvas_item;

uniform vec2 center = vec2(0.5, 0.5);
uniform float speed : hint_range(0.0, 2.0, 0.01) = 0.2;
uniform float phase = 0.0;
uniform float size : hint_range(0.05, 5.0, 0.01) = 1.155;

// Цвета с поддержкой прозрачности (RGBA)
uniform vec4 inner_color : source_color = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform vec4 outer_color : source_color = vec4(0.0, 1.0, 0.0, 1.0);
// По умолчанию фон полностью прозрачный (альфа = 0.0)
uniform vec4 background_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);

uniform float ring_shift : hint_range(-0.4, 0.4, 0.005) = 0.0;
uniform float ring_sharpness : hint_range(0.05, 3.0, 0.01) = 1.0;
uniform float FALLOFF : hint_range(-10.0, 10.0, 0.01) = 2.0;

// Мягкое затухание у границ прямоугольника, чтобы вихрь не обрезался рамкой ноды
uniform float edge_fade : hint_range(0.0, 1.0, 0.01) = 0.25;

uniform vec2 custom_resolution = vec2(0.0, 0.0);

const float TWIST = 1.4;
const float FIELD = 2.8;
const float WARP = 2.0;
const float BULGE = -0.4;

uniform sampler3D noise_tex : filter_linear, repeat_enable;
const float NOISE_PERIOD = 8.0;
uniform float noise_gain : hint_range(0.0, 2.0, 0.01) = 1.0;

const int OCTAVES_X = 2;
const int OCTAVES_Y = 3;
const int OCTAVES_R = 3;

float snoise(vec3 v) {
	return (texture(noise_tex, v * (1.0 / NOISE_PERIOD)).r * 2.0 - 1.0) * noise_gain;
}

float fbm3d(vec3 x, int it) {
	float v = 0.0;
	float a = 0.5;
	vec3 shift = vec3(100.0);
	
	for (int i = 0; i < it; ++i) {
		v += a * snoise(x);
		x = x * 2.0 + shift;
		a *= 0.5;
	}
	return v;
}

vec2 rot(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

void fragment() {
	float aspect = 1.0;
	if (custom_resolution.x > 0.0 && custom_resolution.y > 0.0) {
		aspect = custom_resolution.x / custom_resolution.y;
	} else {
		aspect = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	}

	vec2 uv = ((UV - center) * vec2(aspect, 1.0)) / size;

	float rad = sqrt(dot(uv, uv) + 0.001);
	float lr = log(rad);
	vec2 p = rot(uv, -lr * TWIST) * FIELD;
	
	float t = TIME * speed + phase;

	float x = fbm3d(vec3(p, lr * 0.3 + t * 0.1), OCTAVES_X);
	float y = fbm3d(vec3(p, lr * 0.5 + t * 0.1), OCTAVES_Y);
	vec2 q = vec2(x, y);

	float r = fbm3d(vec3(p + q * WARP, lr * 0.4 + t * 0.2), OCTAVES_R);

	float rr = rad * (1.0 + r * BULGE);
	float c = 1.0 - exp(-rr * FALLOFF);

	vec3 band_mid = vec3(0.375, 0.4, 0.5) + ring_shift;
	vec3 band_half = vec3(0.175, 0.1, 0.075) * ring_sharpness;
	vec3 bands = smoothstep(band_mid - band_half, band_mid + band_half, vec3(c));

	// Смешиваем сразу vec4 (включая альфа-канал)
	vec4 col = inner_color;
	col = mix(col, mid_color, bands.x);
	col = mix(col, outer_color, bands.y);
	col = mix(col, background_color, bands.z);

	// Защита от обрезки по краям UV-квадрата (работает даже при сильном noise_gain или малом FALLOFF)
	float dist_to_center = length((UV - center) * 2.0);
	float vignette = 1.0 - smoothstep(1.0 - edge_fade, 1.0, dist_to_center);
	col.a *= vignette;

	COLOR = col;
}
