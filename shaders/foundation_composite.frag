#version 330 core

in vec2 v_uv;
out vec4 fragColor;

uniform vec2 u_resolution;
uniform float u_time;
uniform float u_lightning;
uniform float u_fade_alpha;
uniform sampler2D u_scene_tex;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(41.2, 289.1))) * 37123.551);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

float luma(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

vec3 bloom_source(vec3 color) {
    float bright = smoothstep(0.42, 0.96, luma(color));
    return color * bright;
}

vec3 sample_soft_bloom(vec2 uv) {
    vec2 px = 1.0 / max(u_resolution, vec2(1.0));
    vec3 sum = bloom_source(texture(u_scene_tex, uv).rgb) * 0.16;

    sum += bloom_source(texture(u_scene_tex, uv + vec2( 1.5,  0.0) * px).rgb) * 0.10;
    sum += bloom_source(texture(u_scene_tex, uv + vec2(-1.5,  0.0) * px).rgb) * 0.10;
    sum += bloom_source(texture(u_scene_tex, uv + vec2( 0.0,  1.5) * px).rgb) * 0.10;
    sum += bloom_source(texture(u_scene_tex, uv + vec2( 0.0, -1.5) * px).rgb) * 0.10;

    sum += bloom_source(texture(u_scene_tex, uv + vec2( 2.4,  1.6) * px).rgb) * 0.08;
    sum += bloom_source(texture(u_scene_tex, uv + vec2(-2.4,  1.6) * px).rgb) * 0.08;
    sum += bloom_source(texture(u_scene_tex, uv + vec2( 2.4, -1.6) * px).rgb) * 0.08;
    sum += bloom_source(texture(u_scene_tex, uv + vec2(-2.4, -1.6) * px).rgb) * 0.08;

    sum += bloom_source(texture(u_scene_tex, uv + vec2( 4.2,  0.0) * px).rgb) * 0.05;
    sum += bloom_source(texture(u_scene_tex, uv + vec2(-4.2,  0.0) * px).rgb) * 0.05;
    sum += bloom_source(texture(u_scene_tex, uv + vec2( 0.0,  4.2) * px).rgb) * 0.05;
    sum += bloom_source(texture(u_scene_tex, uv + vec2( 0.0, -4.2) * px).rgb) * 0.05;

    return sum;
}

vec3 color_grade(vec3 color) {
    float lum = luma(color);

    color = max(color, vec3(0.0));
    color = color / (1.0 + color * 0.14);
    color = pow(color, vec3(0.94));
    color = mix(vec3(lum), color, 1.05);
    color *= vec3(0.93, 0.98, 1.04);
    color += vec3(0.006, 0.008, 0.012) * smoothstep(0.04, 0.30, lum);

    return max(color, vec3(0.0));
}

void main() {
    float aspect = u_resolution.x / u_resolution.y;
    vec2 uv = v_uv;
    vec3 color = texture(u_scene_tex, uv).rgb;
    vec3 bloom = sample_soft_bloom(uv);
    float vignette = smoothstep(1.20, 0.22, length(vec2((uv.x - 0.5) * aspect, uv.y - 0.53)));
    float grain = hash(floor(uv * u_resolution.xy * 0.5) + u_time * 24.0) - 0.5;
    float lightningBloom = exp(-pow((uv.y - 0.40) / 0.30, 2.0)) * u_lightning;
    float stormVeil = noise(vec2((uv.x - 0.5) * aspect * 5.2 + u_time * 0.18, uv.y * 2.6 - u_time * 0.05));

    color += bloom * (0.12 + 0.08 * u_lightning);
    color = color_grade(color);
    color += vec3(0.020, 0.026, 0.036) * stormVeil * 0.10;
    color += vec3(0.050, 0.058, 0.072) * lightningBloom * (0.35 + 0.65 * stormVeil);
    color += vec3(0.028, 0.034, 0.046) * u_lightning * 0.45;
    color += grain * 0.010;
    color *= vignette;
    color *= (1.0 - u_fade_alpha);

    fragColor = vec4(color, 1.0);
}
