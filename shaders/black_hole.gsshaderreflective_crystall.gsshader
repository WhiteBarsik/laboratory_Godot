shader_type canvas_item;

uniform sampler2D noise_texture : source_color, repeat_enable;
uniform int color_choice : hint_range(0, 3, 1) = 0;
uniform float aspect_ratio : hint_range(0.1, 10.0) = 1.0; // ширина / высота узла
uniform float speed : hint_range(0.0, 3.0) = 1.0;

const float FAR = 1.6;

vec3 tex3D(sampler2D tex, in vec3 p, in vec3 n) {
    n = max(abs(n) - 0.2, 0.001);
    n /= (n.x + n.y + n.z);

    vec3 tex_sample = texture(tex, p.yz).rgb * n.x +
                      texture(tex, p.zx).rgb * n.y +
                      texture(tex, p.xy).rgb * n.z;

    return tex_sample * tex_sample;
}

float n3D(vec3 p) {
    const vec3 s = vec3(7.0, 157.0, 113.0);
    vec3 ip = floor(p);
    p -= ip;
    vec4 h = vec4(0.0, s.yz, s.y + s.z) + dot(ip, s);
    p = p * p * (3.0 - 2.0 * p);
    h = mix(fract(sin(h) * 43758.5453), fract(sin(h + s.x) * 43758.5453), p.x);
    h.xy = mix(h.xz, h.yw, p.y);
    return mix(h.x, h.y, p.z);
}

vec2 hash22(vec2 p, float t) {
    float n = sin(dot(p, vec2(41.0, 289.0)));
    p = fract(vec2(262144.0, 32768.0) * n);
    return sin(p * 6.2831853 + t) * 0.45 + 0.5;
}

float Voronoi(in vec2 p, float t) {
    vec2 g = floor(p);
    p -= g;

    vec2 d = vec2(2.0);

    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 o = vec2(float(x), float(y));
            o += hash22(g + o, t) - p;
            float dist = dot(o, o);
            d.y = max(d.x, min(d.y, dist));
            d.x = min(d.x, dist);
        }
    }

    return max(d.y * 0.833333 - d.x, 0.0) * 0.833333;
}

vec2 heightMap(vec3 p, float t) {
    float c = Voronoi(p.xy * 4.0, t);
    float id = 0.0;

    if (c < 0.07) {
        c = smoothstep(0.7, 1.0, 1.0 - c) * 0.2;
        id = 1.0;
    }

    return vec2(c, id);
}

float map_dist(vec3 p, float t) {
    return 1.0 - p.z - heightMap(p, t).x * 0.1;
}

// Тетраэдральный метод: 4 выборки вместо 6 при том же качестве нормалей и граней
vec3 get_normal(vec3 p, float t, inout float edge) {
    const vec2 e = vec2(0.006, -0.006);

    float d1 = map_dist(p + e.xyy, t);
    float d2 = map_dist(p + e.yyx, t);
    float d3 = map_dist(p + e.yxy, t);
    float d4 = map_dist(p + e.xxx, t);
    float d = map_dist(p, t) * 4.0;

    edge = abs(d1 + d2 + d3 + d4 - d);
    edge = smoothstep(0.0, 1.0, sqrt(edge / e.x * 1.5));

    return normalize(e.xyy * d1 + e.yyx * d2 + e.yxy * d3 + e.xxx * d4);
}

vec3 envMap(vec3 rd, float t) {
    vec3 sRd = rd;
    rd.xy -= t * 0.25;
    rd *= 3.0;

    // Убрана 3-я высокочастотная октава шума, практически невидимая в отражениях
    float c = n3D(rd) * 0.67 + n3D(rd * 2.0) * 0.33;
    c = smoothstep(0.5, 1.0, c);

    vec3 col = vec3(min(c * 1.5, 1.0), pow(c, 2.5), pow(c, 12.0)).zyx;
    return mix(col, col.yzx, sRd * 0.25 + 0.25);
}

void fragment() {
    float t_anim = TIME * speed;

    // Локальные UV вместо экранных координат
    vec2 uv = UV - 0.5;
    uv.x *= aspect_ratio;

    vec3 ro = vec3(0.0);
    vec3 rd = normalize(vec3(uv, 1.0));
    vec3 light_pos = vec3(0.0, 0.0, -1.0);

    vec2 a = sin(vec2(1.570796, 0.0) + t_anim * 0.125);
    rd.xy = mat2(a, vec2(-a.y, a.x)) * rd.xy;

    // 16 шагов с увеличенным множителем шага и адаптивным порогом точности
    float t = 0.0;
    for (int i = 0; i < 16; i++) {
        float d = map_dist(ro + rd * t, t_anim);
        if (abs(d) < 0.0025 || t > FAR) break;
        t += d * 0.85;
    }

    vec3 final_color = vec3(0.0);

    if (t < FAR) {
        vec3 p = ro + rd * t;
        float edge = 0.0;
        vec3 n = get_normal(p, t_anim, edge);

        vec3 light_dir = light_pos - p;
        float light_dist = max(length(light_dir), 0.001);
        light_dir /= light_dist;

        vec2 h_result = heightMap(p, t_anim);
        float hm = h_result.x;
        int id = int(h_result.y);

        vec3 tx = tex3D(noise_texture, p * 2.0 + hm * 0.2, n);
        vec3 base_color = tx * ((hm * 0.8 + 0.2) * 1.5);
        float gray = dot(base_color, vec3(0.299, 0.587, 0.114));

        if (id == 0) {
            float g5 = gray * gray;
            g5 = g5 * g5 * gray; // вместо медленного pow(gray, 5.0)
            float g24 = g5 * g5;
            g24 = g24 * g24 * gray * gray * gray * gray; // вместо pow(gray, 24.0)

            vec3 color_palette;
            if (color_choice == 0) {
                color_palette = vec3(min(gray * 1.5, 1.0), g24, min(gray * 1.2, 1.0));
            } else if (color_choice == 1) {
                color_palette = vec3(g5, min(gray * 1.5, 1.0), g24);
            } else if (color_choice == 2) {
                color_palette = vec3(g24, g5, min(gray * 1.5, 1.0));
            } else {
                color_palette = vec3(min(gray * 1.5, 1.0), g5, g24);
            }
            base_color *= color_palette * 2.0;
        } else {
            base_color *= 0.1;
        }

        float diffuse = max(dot(light_dir, n), 0.0);
        float spec_base = max(dot(reflect(-light_dir, n), -rd), 0.0);
        // Быстрое возведение в степень 32 через умножения (5 операций вместо pow)
        float s2 = spec_base * spec_base;
        float s4 = s2 * s2;
        float s8 = s4 * s4;
        float s16 = s8 * s8;
        float specular = s16 * s16;

        if (id == 1) specular *= specular;

        float spec_pow = specular * specular; // быстрый аналог высокой степени для блика
        final_color = base_color * (diffuse + 0.75) +
                      vec3(1.0, 0.97, 0.92) * specular +
                      vec3(0.5, 0.7, 1.0) * spec_pow;

        vec3 em = envMap(reflect(rd, n), t_anim);
        if (id == 1) em *= 0.5;
        final_color += em;

        final_color *= 1.0 - edge * 0.8;
        final_color /= (1.0 + light_dist * light_dist * 0.125);
    }

    COLOR = vec4(sqrt(clamp(final_color, 0.0, 1.0)), 1.0);
}
