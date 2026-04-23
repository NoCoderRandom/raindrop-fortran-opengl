#version 330 core

in vec2 v_local;

uniform float u_time;
uniform float u_lightning;
uniform float u_fog_density;
uniform float u_hero_alpha;
uniform float u_hero_highlight;
uniform float u_hero_tail;
uniform float u_hero_shear;
uniform vec3 u_color_tint;

out vec4 fragColor;

float saturate(float x) {
    return clamp(x, 0.0, 1.0);
}

float ellipse_blob(vec2 p, vec2 scale, float softness) {
    float d = length(p / scale);
    return 1.0 - smoothstep(1.0 - softness, 1.0 + softness, d);
}

void main() {
    vec2 q = v_local;
    float tailAmount = saturate(u_hero_tail);
    float shearAmount = saturate(u_hero_shear);
    float y = q.y;
    float bodyGate;
    float bulbWidth;
    float taperT;
    float taperWidth;
    float halfWidth;
    float edge;
    float silhouette;
    float inner;
    float xNorm;
    float rim;
    float fresnel;
    float core;
    float lowerMass;
    float leadGlint;
    float crescentGlint;
    float innerGlow;
    float shearSparkle;
    float lowerShade;
    float alpha;
    vec3 color;

    q.x += 0.006 * sin(u_time * 1.25 + q.y * 2.4) * (0.35 + 0.65 * smoothstep(-0.18, 0.98, q.y));
    q.x += 0.003 * sin(u_time * 2.10 - q.y * 3.2) * (0.20 + 0.80 * tailAmount);
    q.x += 0.004 * sin(u_time * 2.80 + q.y * 3.8) * shearAmount * smoothstep(-0.08, 0.86, q.y);
    q.y = -q.y;
    y = q.y;

    bodyGate = smoothstep(-0.98, -0.78, y) * (1.0 - smoothstep(1.00, 1.16, y));
    bulbWidth = 0.49 * sqrt(max(0.0, 1.0 - pow((y + 0.35) / 0.62, 2.0)));
    taperT = smoothstep(-0.16, 1.03, y);
    taperWidth = mix(0.36, 0.035, taperT) * (1.0 - smoothstep(0.98, 1.16, y));
    taperWidth *= smoothstep(-0.28, -0.02, y);
    halfWidth = max(bulbWidth, taperWidth);

    edge = 0.035;
    silhouette = bodyGate * (1.0 - smoothstep(halfWidth, halfWidth + edge, abs(q.x)));
    inner = bodyGate * (1.0 - smoothstep(halfWidth * 0.70, halfWidth * 0.70 + edge * 1.5, abs(q.x)));
    inner *= smoothstep(-0.88, -0.58, y) * (1.0 - smoothstep(0.82, 1.03, y));

    xNorm = q.x / max(halfWidth, 0.035);
    rim = silhouette * smoothstep(0.58, 1.03, abs(xNorm));
    fresnel = pow(rim, 1.15);
    core = ellipse_blob(vec2(q.x * 0.95, q.y + 0.25), vec2(0.34, 0.50), 0.22) * silhouette;
    lowerMass = ellipse_blob(vec2(q.x * 0.86, q.y + 0.42), vec2(0.42, 0.40), 0.28) * silhouette;

    leadGlint = ellipse_blob(
        vec2(q.x + 0.15 + 0.018 * sin(u_time * 1.8), q.y + 0.47 + 0.015 * sin(u_time * 2.1)),
        vec2(0.095, 0.155),
        0.34
    ) * silhouette;
    crescentGlint = ellipse_blob(vec2(q.x + 0.20, q.y + 0.14), vec2(0.14, 0.34), 0.38);
    crescentGlint *= 1.0 - ellipse_blob(vec2(q.x + 0.14, q.y + 0.08), vec2(0.14, 0.30), 0.32);
    crescentGlint = max(crescentGlint, 0.0) * silhouette;
    innerGlow = ellipse_blob(
        vec2(q.x - 0.06 * sin(u_time * 1.3), q.y + 0.04 + 0.025 * sin(u_time * 1.1)),
        vec2(0.31, 0.46),
        0.50
    ) * silhouette;
    shearSparkle = ellipse_blob(vec2(q.x + 0.18, q.y - 0.02), vec2(0.08, 0.16), 0.45) * shearAmount * silhouette;
    lowerShade = ellipse_blob(vec2(q.x * 0.88, q.y + 0.58), vec2(0.38, 0.26), 0.46) * silhouette;

    color = u_color_tint * (0.34 + 0.28 * innerGlow + 0.12 * core);
    color = mix(color, vec3(0.68, 0.82, 0.98), core * 0.42 + lowerMass * 0.20);
    color += vec3(0.34, 0.52, 0.82) * fresnel * (0.32 + 0.18 * u_hero_highlight);
    color += vec3(0.78, 0.90, 1.00) * crescentGlint * 0.30;
    color += vec3(1.00, 1.00, 1.00) * leadGlint * (0.76 + 0.34 * u_hero_highlight + 0.14 * u_lightning);
    color += vec3(0.86, 0.95, 1.00) * shearSparkle * 0.28;
    color -= vec3(0.05, 0.07, 0.10) * lowerShade * 0.20;
    color *= mix(1.0, 0.88, u_fog_density * 0.36);

    alpha = silhouette * u_hero_alpha * clamp(0.74 + 0.20 * inner + 0.08 * fresnel, 0.0, 0.98);

    if (alpha < 0.003) discard;
    fragColor = vec4(color, alpha);
}
