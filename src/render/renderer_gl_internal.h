#ifndef RD_RENDERER_GL_INTERNAL_H
#define RD_RENDERER_GL_INTERNAL_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#define GL_GLEXT_PROTOTYPES
#include <GLFW/glfw3.h>

#define RD_CAPTURE_PATH_LEN 1024

typedef struct {
    float x;
    float y;
    float depth;
    float angle;
    float sx;
    float sy;
    float softness;
    float kind;
    float r;
    float g;
    float b;
    float a;
    float emissive;
    float tail;
    float aux0;
    float aux1;
} sprite_instance;

typedef struct {
    float time;
    float camera_x;
    float camera_y;
    float zoom;
    float lightning;
    float storm_mix;
    float fade_alpha;
    float puddle_level;
    float ripple_x;
    float ripple_y;
    float ripple_radius;
    float ripple_alpha;
    float ripple_thickness;
    float title_alpha;
    float fog_density;
    float hero_x;
    float hero_y;
    float hero_depth;
    float hero_angle;
    float hero_scale;
    float hero_alpha;
    float hero_highlight;
    float hero_tail;
    float hero_shear;
} frame_params;

typedef struct {
    float resolution_x;
    float resolution_y;
    float time;
    float camera_x;
    float camera_y;
    float zoom;
    float aspect;
} rd_view_uniforms;

typedef struct {
    GLuint program;
    GLint loc_resolution;
    GLint loc_time;
    GLint loc_camera;
    GLint loc_zoom;
    GLint loc_lightning;
    GLint loc_storm_mix;
    GLint loc_fade_alpha;
    GLint loc_puddle_level;
    GLint loc_ripple_center;
    GLint loc_ripple_radius;
    GLint loc_ripple_alpha;
    GLint loc_ripple_thickness;
    GLint loc_fog_density;
    GLint loc_scene_tex;
    GLint loc_hero_pos;
    GLint loc_hero_angle;
    GLint loc_hero_scale;
    GLint loc_hero_alpha;
    GLint loc_hero_highlight;
    GLint loc_hero_tail;
    GLint loc_hero_shear;
    GLint loc_color_tint;
} rd_shader_program;

typedef struct {
    GLuint vao;
    GLuint instance_vbo;
    size_t capacity;
} rd_particle_geometry;

typedef struct {
    GLuint vao;
    GLuint vbo;
    GLuint ebo;
    GLsizei index_count;
} rd_mesh_geometry;

typedef struct {
    GLuint fbo;
    GLuint color_tex;
    GLuint depth_rbo;
    int width;
    int height;
} rd_framebuffer;

typedef struct {
    GLFWwindow *window;
    GLuint fullscreen_vao;
    int width;
    int height;
    bool capture_enabled;
    bool vsync_enabled;
    char capture_dir[RD_CAPTURE_PATH_LEN];
    char shader_root[RD_CAPTURE_PATH_LEN];
    int frame_index;
    size_t sprite_capacity;
    size_t title_capacity;
    sprite_instance *sorted_sprites;
    sprite_instance *title_sprites;
    rd_shader_program background_program;
    rd_shader_program particle_program;
    rd_shader_program mesh_program;
    rd_shader_program composite_program;
    rd_particle_geometry particle_geometry;
    rd_mesh_geometry hero_mesh;
    rd_framebuffer scene_framebuffer;
} rd_renderer;

#endif
