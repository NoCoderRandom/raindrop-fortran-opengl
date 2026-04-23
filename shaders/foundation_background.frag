#version 330 core

in vec2 v_uv;
out vec4 fragColor;

uniform vec2 u_resolution;
uniform float u_time;
uniform vec2 u_camera;
uniform float u_zoom;
uniform float u_lightning;
uniform float u_storm_mix;
uniform float u_fade_alpha;
uniform float u_puddle_level;
uniform vec2 u_ripple_center;
uniform float u_ripple_radius;
uniform float u_ripple_alpha;
uniform float u_ripple_thickness;
uniform float u_fog_density;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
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

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; ++i) {
        v += a * noise(p);
        p = p * 2.03 + vec2(1.7, 9.2);
        a *= 0.52;
    }
    return v;
}

mat2 rot2(float a) {
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c);
}

vec2 world_to_uv(vec2 world) {
    float aspect = u_resolution.x / u_resolution.y;
    vec2 clip = vec2(
        (world.x - u_camera.x) * u_zoom / aspect,
        (world.y - u_camera.y) * u_zoom
    );
    return clip * 0.5 + 0.5;
}

void main() {
    float aspect = u_resolution.x / u_resolution.y;
    vec2 uv = v_uv;
    vec2 p = vec2((uv.x - 0.5) * aspect, uv.y);
    float safeZoom = max(u_zoom, 0.001);
    vec2 world = vec2(
        p.x / safeZoom + u_camera.x,
        uv.y / safeZoom + u_camera.y
    );
    float stormWeight = mix(0.72, 1.16, u_storm_mix);
    float cloudFar = fbm(rot2(0.08) * vec2(p.x * 1.35 + u_time * 0.012, p.y * 2.2 - u_camera.y * 0.03));
    float cloudMid = fbm(rot2(-0.16) * vec2(p.x * 2.7 - u_time * 0.025, p.y * 4.4 + u_camera.x * 0.02));
    float shelf = smoothstep(0.40, 0.84, cloudMid + (1.0 - uv.y) * 0.34);
    float farMist = fbm(rot2(-0.10) * vec2(p.x * 2.2 + u_time * 0.04, p.y * 3.0 - u_camera.y * 0.05));
    float midMist = fbm(rot2(-0.36) * vec2(p.x * 4.8 + u_time * 0.18, p.y * 1.8 - u_time * 0.05));
    float speedVeil = fbm(rot2(-0.42) * vec2(p.x * 7.0 + u_time * 0.32, p.y * 1.2 - u_time * 0.10));
    float lowFogBand = 1.0 - smoothstep(0.08, 0.72, uv.y);
    float midFogBand = smoothstep(0.18, 0.80, uv.y) * (1.0 - smoothstep(0.56, 0.98, uv.y));
    float volumeFog = lowFogBand * (0.48 + 0.52 * midMist) + midFogBand * farMist * 0.28 + speedVeil * 0.12;
    float lightningMask = smoothstep(0.28, 0.86, cloudFar * 0.62 + cloudMid * 0.58 + (1.0 - uv.y) * 0.20);
    float lightningVeil = exp(-pow((uv.y - 0.38) / 0.28, 2.0));
    vec3 sky = mix(vec3(0.006, 0.010, 0.018), vec3(0.040, 0.050, 0.070), smoothstep(0.0, 1.0, uv.y));
    vec3 cloudTone = mix(vec3(0.020, 0.028, 0.040), vec3(0.078, 0.088, 0.108), cloudFar);

    sky += cloudTone * (0.42 + 0.32 * stormWeight);
    sky = mix(sky, vec3(0.015, 0.020, 0.030), shelf * 0.52);
    sky += vec3(0.016, 0.020, 0.028) * speedVeil * lowFogBand;
    sky = mix(sky, vec3(0.110, 0.122, 0.142), clamp(volumeFog * (0.44 + 0.70 * u_fog_density), 0.0, 0.92));
    sky += vec3(0.30, 0.33, 0.38) * u_lightning * (0.32 + 0.68 * lightningMask);
    sky += vec3(0.12, 0.14, 0.18) * lightningVeil * u_lightning * 0.36;

    float puddleScreen = world_to_uv(vec2(0.0, u_puddle_level)).y;
    float puddleBand = clamp(1.0 - smoothstep(puddleScreen, puddleScreen + 0.22, uv.y), 0.0, 1.0);
    float puddleNoise = fbm(vec2(world.x * 0.42 + u_time * 0.06, uv.y * 11.5 - u_time * 0.02));
    vec3 puddle = mix(vec3(0.005, 0.007, 0.012), vec3(0.026, 0.032, 0.042), puddleNoise);
    puddle += vec3(0.014, 0.018, 0.026) * speedVeil * puddleBand;
    puddle += vec3(0.14, 0.16, 0.20) * u_lightning * puddleBand * 0.72;

    vec3 color = mix(sky, puddle, puddleBand);

    vec2 rippleUV = world_to_uv(u_ripple_center);
    float rippleDist = length(vec2((uv.x - rippleUV.x) * aspect, uv.y - rippleUV.y));
    float ripple = exp(-pow((rippleDist - u_ripple_radius) / max(u_ripple_thickness, 0.001), 2.0) * 14.0);
    color += vec3(0.16, 0.20, 0.26) * ripple * u_ripple_alpha * puddleBand;

    float vignette = smoothstep(1.20, 0.18, length(vec2((uv.x - 0.5) * aspect, uv.y - 0.54)));
    color *= vignette;
    color *= (1.0 - u_fade_alpha);

    fragColor = vec4(color, 1.0);
}
