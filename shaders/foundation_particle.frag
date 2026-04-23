#version 330 core

in vec2 v_uv;
in vec4 v_color;
in vec2 v_misc;
flat in float v_kind;
flat in float v_softness;

uniform float u_time;

out vec4 fragColor;

void main() {
    vec2 q = v_uv;
    float alpha = 0.0;
    vec3 color = v_color.rgb;
    float tailAmount = clamp(v_misc.y, 0.0, 1.0);
    float shimmer = 0.92 + 0.08 * sin(u_time * 4.0 + v_misc.x * 12.0 + q.y * 2.0);

    if (v_kind < 0.5) {
        float body = 1.0 - smoothstep(0.72 - v_softness * 0.2, 1.02, length(vec2(q.x * 1.15, q.y * 0.72)));
        float core = exp(-7.0 * dot(q, q));
        alpha = body * v_color.a;
        color += core * 0.12 * (0.5 + v_misc.x);
    } else if (v_kind < 1.5) {
        float body = 1.0 - smoothstep(0.48, 0.88, length(vec2(q.x * 0.82, q.y + 0.28)));
        float tailWidth = mix(0.24, 0.06, smoothstep(-0.02, 0.95, q.y));
        float trail = (1.0 - smoothstep(tailWidth, tailWidth + 0.08, abs(q.x))) *
            smoothstep(0.02, 0.38, q.y) *
            (1.0 - smoothstep(0.50 + tailAmount * 0.45, 0.92 + tailAmount * 0.62, q.y));
        float highlight = exp(-18.0 * dot(vec2(q.x * 0.78 - 0.10, q.y + 0.44), vec2(q.x * 0.78 - 0.10, q.y + 0.44)));
        alpha = clamp(body * 0.96 + trail * (0.20 + 0.56 * tailAmount), 0.0, 1.0) * v_color.a;
        color = mix(color, vec3(0.95, 0.98, 1.0), highlight * 0.82 + trail * 0.24);
    } else if (v_kind < 2.5) {
        float streak = exp(-7.0 * (q.x * q.x * mix(3.1, 2.0, tailAmount) + (q.y - 0.08) * (q.y - 0.08) / mix(0.62, 1.34, tailAmount)));
        float fade = smoothstep(-1.0, 0.18, q.y) * (1.0 - smoothstep(0.42 + tailAmount * 0.30, 0.96 + tailAmount * 0.48, q.y));
        alpha = streak * fade * (0.88 + 0.26 * tailAmount) * v_color.a;
        color = mix(color, vec3(0.95, 0.97, 1.0), 0.30 + tailAmount * 0.34);
    } else if (v_kind < 3.5) {
        float puff = exp(-4.4 * dot(q, q));
        alpha = puff * v_color.a;
        color += puff * 0.10;
    } else {
        float edge = max(abs(q.x), abs(q.y));
        alpha = (1.0 - smoothstep(0.86, 1.0, edge)) * v_color.a;
    }

    alpha *= shimmer;
    if (alpha < 0.003) discard;
    fragColor = vec4(color, alpha);
}
