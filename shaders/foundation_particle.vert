#version 330 core

layout(location = 0) in vec4 a_pos;
layout(location = 1) in vec4 a_shape;
layout(location = 2) in vec4 a_color;
layout(location = 3) in vec4 a_misc;

uniform vec2 u_resolution;
uniform float u_time;
uniform vec2 u_camera;
uniform float u_zoom;

out vec2 v_uv;
out vec4 v_color;
out vec2 v_misc;
flat out float v_kind;
flat out float v_softness;

const vec2 kCorner[6] = vec2[](
    vec2(-1.0, -1.0),
    vec2(1.0, -1.0),
    vec2(1.0, 1.0),
    vec2(-1.0, -1.0),
    vec2(1.0, 1.0),
    vec2(-1.0, 1.0)
);

void main() {
    float aspect = u_resolution.x / u_resolution.y;
    vec2 local = kCorner[gl_VertexID];
    vec2 center;
    vec2 offset;

    if (a_shape.w > 3.5) {
        center = a_pos.xy;
        offset = local * a_shape.xy;
    } else {
        float cs = cos(a_pos.w);
        float sn = sin(a_pos.w);
        mat2 rot = mat2(cs, -sn, sn, cs);
        vec2 worldOffset = rot * (local * a_shape.xy);
        center = vec2(
            (a_pos.x - u_camera.x) * u_zoom / aspect,
            (a_pos.y - u_camera.y) * u_zoom
        );
        offset = vec2(worldOffset.x * u_zoom / aspect, worldOffset.y * u_zoom);
    }

    v_uv = local;
    v_color = a_color;
    v_misc = a_misc.xy;
    v_kind = a_shape.w;
    v_softness = a_shape.z;
    gl_Position = vec4(center + offset, 0.0, 1.0);
}
