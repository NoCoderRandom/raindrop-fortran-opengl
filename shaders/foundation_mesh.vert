#version 330 core

layout(location = 0) in vec2 a_position;
layout(location = 1) in vec2 a_local;

uniform vec2 u_resolution;
uniform float u_time;
uniform vec2 u_camera;
uniform float u_zoom;
uniform vec2 u_hero_pos;
uniform float u_hero_angle;
uniform float u_hero_scale;
uniform float u_hero_tail;

out vec2 v_local;

void main() {
    float aspect = u_resolution.x / u_resolution.y;
    float tailStretch = 1.0 + u_hero_tail * 0.48;
    float widthScale = 1.06 - u_hero_tail * 0.06;
    float flowPulse = sin(u_time * 1.05 + u_hero_tail * 1.2);
    float cs = cos(u_hero_angle);
    float sn = sin(u_hero_angle);
    mat2 rot = mat2(cs, -sn, sn, cs);
    vec2 shapedPosition = vec2(
        a_position.x * widthScale * (1.0 - 0.007 * flowPulse),
        a_position.y * tailStretch * (1.0 + 0.010 * flowPulse)
    );
    vec2 world = u_hero_pos + rot * (shapedPosition * u_hero_scale);
    vec2 clip = vec2(
        (world.x - u_camera.x) * u_zoom / aspect,
        (world.y - u_camera.y) * u_zoom
    );

    v_local = a_local;
    gl_Position = vec4(clip, 0.0, 1.0);
}
