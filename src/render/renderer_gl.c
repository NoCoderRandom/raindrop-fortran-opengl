#include "renderer_gl_internal.h"

#include "gl_camera.h"
#include "gl_capture.h"
#include "gl_framebuffer.h"
#include "gl_geometry.h"
#include "gl_shader.h"
#include "gl_state.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

static GLFWwindow *create_window_with_fallback(int width, int height, bool visible) {
    GLFWwindow *window = NULL;

    glfwDefaultWindowHints();
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 4);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 1);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);
    glfwWindowHint(GLFW_OPENGL_FORWARD_COMPAT, GLFW_TRUE);
    glfwWindowHint(GLFW_VISIBLE, visible ? GLFW_TRUE : GLFW_FALSE);
    glfwWindowHint(GLFW_SAMPLES, 4);
    window = glfwCreateWindow(width, height, "raindrop", NULL, NULL);
    if (window != NULL) return window;

    glfwDefaultWindowHints();
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);
    glfwWindowHint(GLFW_VISIBLE, visible ? GLFW_TRUE : GLFW_FALSE);
    glfwWindowHint(GLFW_SAMPLES, 4);
    return glfwCreateWindow(width, height, "raindrop", NULL, NULL);
}

static int sprite_depth_compare(const void *lhs, const void *rhs) {
    const sprite_instance *a = (const sprite_instance *)lhs;
    const sprite_instance *b = (const sprite_instance *)rhs;

    if (a->depth < b->depth) return -1;
    if (a->depth > b->depth) return 1;
    return 0;
}

static bool file_exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0;
}

static bool resolve_shader_root(char *shader_root, size_t shader_root_size) {
    const char *candidates[] = {"shaders", "../shaders"};
    char probe[RD_CAPTURE_PATH_LEN];
    size_t i;

    for (i = 0; i < sizeof(candidates) / sizeof(candidates[0]); ++i) {
        snprintf(
            probe,
            sizeof(probe),
            "%s/foundation_background.vert",
            candidates[i]
        );
        if (file_exists(probe)) {
            snprintf(shader_root, shader_root_size, "%s", candidates[i]);
            return true;
        }
    }

    fprintf(stderr, "unable to locate shader directory\n");
    return false;
}

static bool build_shader_path(
    char *dst,
    size_t dst_size,
    const char *root,
    const char *filename
) {
    int written = snprintf(dst, dst_size, "%s/%s", root, filename);
    return written > 0 && (size_t)written < dst_size;
}

static bool load_programs(rd_renderer *renderer) {
    char vertex_path[RD_CAPTURE_PATH_LEN];
    char fragment_path[RD_CAPTURE_PATH_LEN];

    if (!resolve_shader_root(renderer->shader_root, sizeof(renderer->shader_root))) {
        return false;
    }

    if (!build_shader_path(vertex_path, sizeof(vertex_path), renderer->shader_root, "foundation_background.vert")) return false;
    if (!build_shader_path(fragment_path, sizeof(fragment_path), renderer->shader_root, "foundation_background.frag")) return false;
    if (!rd_shader_program_load_from_files(&renderer->background_program, vertex_path, fragment_path)) return false;

    if (!build_shader_path(vertex_path, sizeof(vertex_path), renderer->shader_root, "foundation_particle.vert")) return false;
    if (!build_shader_path(fragment_path, sizeof(fragment_path), renderer->shader_root, "foundation_particle.frag")) return false;
    if (!rd_shader_program_load_from_files(&renderer->particle_program, vertex_path, fragment_path)) return false;

    if (!build_shader_path(vertex_path, sizeof(vertex_path), renderer->shader_root, "foundation_mesh.vert")) return false;
    if (!build_shader_path(fragment_path, sizeof(fragment_path), renderer->shader_root, "foundation_mesh.frag")) return false;
    if (!rd_shader_program_load_from_files(&renderer->mesh_program, vertex_path, fragment_path)) return false;

    if (!build_shader_path(vertex_path, sizeof(vertex_path), renderer->shader_root, "foundation_composite.vert")) return false;
    if (!build_shader_path(fragment_path, sizeof(fragment_path), renderer->shader_root, "foundation_composite.frag")) return false;
    if (!rd_shader_program_load_from_files(&renderer->composite_program, vertex_path, fragment_path)) return false;

    return true;
}

static const uint8_t *glyph_rows(char ch) {
    static const uint8_t glyph_space[7] = {0, 0, 0, 0, 0, 0, 0};
    static const uint8_t glyph_a[7] = {14, 17, 17, 31, 17, 17, 17};
    static const uint8_t glyph_d[7] = {30, 17, 17, 17, 17, 17, 30};
    static const uint8_t glyph_i[7] = {31, 4, 4, 4, 4, 4, 31};
    static const uint8_t glyph_n[7] = {17, 25, 21, 19, 17, 17, 17};
    static const uint8_t glyph_o[7] = {14, 17, 17, 17, 17, 17, 14};
    static const uint8_t glyph_p[7] = {30, 17, 17, 30, 16, 16, 16};
    static const uint8_t glyph_r[7] = {30, 17, 17, 30, 20, 18, 17};

    switch (ch) {
        case 'A': return glyph_a;
        case 'D': return glyph_d;
        case 'I': return glyph_i;
        case 'N': return glyph_n;
        case 'O': return glyph_o;
        case 'P': return glyph_p;
        case 'R': return glyph_r;
        case ' ': return glyph_space;
        default: return glyph_space;
    }
}

static size_t build_title_overlay(rd_renderer *renderer, float alpha) {
    const char *title = "RAINDROP";
    const float cell_w = 0.016f;
    const float cell_h = 0.036f;
    const float gap_w = 0.007f;
    const int rows = 7;
    const size_t char_count = strlen(title);
    const float total_w = (float)(char_count * 5) * cell_w + (float)(char_count - 1) * gap_w;
    const float start_x = -0.5f * total_w + 0.5f * cell_w;
    const float start_y = -0.12f;
    size_t count = 0;
    size_t i;

    for (i = 0; i < char_count; ++i) {
        const uint8_t *rows_bits = glyph_rows(title[i]);
        int row;
        int col;
        float base_x = start_x + (float)i * (5.0f * cell_w + gap_w);

        for (row = 0; row < rows; ++row) {
            for (col = 0; col < 5; ++col) {
                if ((rows_bits[row] & (1u << (4 - col))) == 0) continue;
                if (count + 2 >= renderer->title_capacity) return count;

                renderer->title_sprites[count++] = (sprite_instance){
                    .x = base_x + (float)col * cell_w + 0.008f,
                    .y = start_y + (float)(rows - 1 - row) * cell_h - 0.010f,
                    .sx = cell_w * 0.60f,
                    .sy = cell_h * 0.56f,
                    .kind = 4.0f,
                    .r = 0.02f,
                    .g = 0.03f,
                    .b = 0.05f,
                    .a = alpha * 0.60f
                };

                renderer->title_sprites[count++] = (sprite_instance){
                    .x = base_x + (float)col * cell_w,
                    .y = start_y + (float)(rows - 1 - row) * cell_h,
                    .sx = cell_w * 0.56f,
                    .sy = cell_h * 0.50f,
                    .kind = 4.0f,
                    .r = 0.92f,
                    .g = 0.95f,
                    .b = 1.00f,
                    .a = alpha
                };
            }
        }
    }

    return count;
}

static void draw_background(
    rd_renderer *renderer,
    const rd_view_uniforms *view,
    const frame_params *params
) {
    glUseProgram(renderer->background_program.program);
    rd_apply_view_uniforms(&renderer->background_program, view);

    if (renderer->background_program.loc_lightning >= 0) {
        glUniform1f(renderer->background_program.loc_lightning, params->lightning);
    }
    if (renderer->background_program.loc_storm_mix >= 0) {
        glUniform1f(renderer->background_program.loc_storm_mix, params->storm_mix);
    }
    if (renderer->background_program.loc_fade_alpha >= 0) {
        glUniform1f(renderer->background_program.loc_fade_alpha, params->fade_alpha);
    }
    if (renderer->background_program.loc_puddle_level >= 0) {
        glUniform1f(renderer->background_program.loc_puddle_level, params->puddle_level);
    }
    if (renderer->background_program.loc_ripple_center >= 0) {
        glUniform2f(
            renderer->background_program.loc_ripple_center,
            params->ripple_x,
            params->ripple_y
        );
    }
    if (renderer->background_program.loc_ripple_radius >= 0) {
        glUniform1f(renderer->background_program.loc_ripple_radius, params->ripple_radius);
    }
    if (renderer->background_program.loc_ripple_alpha >= 0) {
        glUniform1f(renderer->background_program.loc_ripple_alpha, params->ripple_alpha);
    }
    if (renderer->background_program.loc_ripple_thickness >= 0) {
        glUniform1f(renderer->background_program.loc_ripple_thickness, params->ripple_thickness);
    }
    if (renderer->background_program.loc_fog_density >= 0) {
        glUniform1f(renderer->background_program.loc_fog_density, params->fog_density);
    }

    glBindVertexArray(renderer->fullscreen_vao);
    glDrawArrays(GL_TRIANGLES, 0, 3);
    glBindVertexArray(0);
}

static void draw_particles(
    rd_renderer *renderer,
    const rd_view_uniforms *view,
    const sprite_instance *sprites,
    size_t count
) {
    if (count == 0) return;

    glUseProgram(renderer->particle_program.program);
    rd_apply_view_uniforms(&renderer->particle_program, view);
    rd_particle_geometry_upload(&renderer->particle_geometry, sprites, count);
    rd_particle_geometry_draw(&renderer->particle_geometry, count);
}

static void draw_hero(
    rd_renderer *renderer,
    const rd_view_uniforms *view,
    const frame_params *params
) {
    float fogged_highlight;

    if (params->hero_alpha <= 0.001f || params->hero_scale <= 0.001f) return;

    glUseProgram(renderer->mesh_program.program);
    rd_apply_view_uniforms(&renderer->mesh_program, view);

    if (renderer->mesh_program.loc_lightning >= 0) {
        glUniform1f(renderer->mesh_program.loc_lightning, params->lightning);
    }
    if (renderer->mesh_program.loc_fog_density >= 0) {
        glUniform1f(renderer->mesh_program.loc_fog_density, params->fog_density);
    }
    if (renderer->mesh_program.loc_hero_pos >= 0) {
        glUniform2f(renderer->mesh_program.loc_hero_pos, params->hero_x, params->hero_y);
    }
    if (renderer->mesh_program.loc_hero_angle >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_angle, params->hero_angle);
    }

    rd_state_enable_translucent_blend();
    if (renderer->mesh_program.loc_hero_scale >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_scale, params->hero_scale * 1.72f);
    }
    if (renderer->mesh_program.loc_hero_alpha >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_alpha, params->hero_alpha);
    }
    fogged_highlight = params->hero_highlight * (1.0f - params->fog_density * 0.22f);
    if (renderer->mesh_program.loc_hero_highlight >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_highlight, fogged_highlight);
    }
    if (renderer->mesh_program.loc_hero_tail >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_tail, params->hero_tail);
    }
    if (renderer->mesh_program.loc_hero_shear >= 0) {
        glUniform1f(renderer->mesh_program.loc_hero_shear, params->hero_shear);
    }
    if (renderer->mesh_program.loc_color_tint >= 0) {
        glUniform3f(renderer->mesh_program.loc_color_tint, 0.78f, 0.88f, 0.99f);
    }
    rd_mesh_geometry_draw(&renderer->hero_mesh);
}

static void draw_composite(
    rd_renderer *renderer,
    const rd_view_uniforms *view,
    const frame_params *params
) {
    rd_framebuffer_bind_default(renderer->width, renderer->height);
    glClear(GL_COLOR_BUFFER_BIT);

    glUseProgram(renderer->composite_program.program);
    rd_apply_view_uniforms(&renderer->composite_program, view);
    if (renderer->composite_program.loc_lightning >= 0) {
        glUniform1f(renderer->composite_program.loc_lightning, params->lightning);
    }
    if (renderer->composite_program.loc_fade_alpha >= 0) {
        glUniform1f(renderer->composite_program.loc_fade_alpha, params->fade_alpha);
    }
    if (renderer->composite_program.loc_scene_tex >= 0) {
        glUniform1i(renderer->composite_program.loc_scene_tex, 0);
    }

    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, renderer->scene_framebuffer.color_tex);
    glBindVertexArray(renderer->fullscreen_vao);
    glDrawArrays(GL_TRIANGLES, 0, 3);
    glBindVertexArray(0);
}

static void renderer_cleanup(rd_renderer *renderer) {
    if (renderer == NULL) return;

    rd_framebuffer_destroy(&renderer->scene_framebuffer);
    rd_mesh_geometry_destroy(&renderer->hero_mesh);
    rd_particle_geometry_destroy(&renderer->particle_geometry);
    rd_shader_program_destroy(&renderer->composite_program);
    rd_shader_program_destroy(&renderer->mesh_program);
    rd_shader_program_destroy(&renderer->particle_program);
    rd_shader_program_destroy(&renderer->background_program);

    if (renderer->fullscreen_vao != 0) {
        glDeleteVertexArrays(1, &renderer->fullscreen_vao);
    }

    free(renderer->sorted_sprites);
    free(renderer->title_sprites);

    if (renderer->window != NULL) {
        glfwDestroyWindow(renderer->window);
    }
    glfwTerminate();
    free(renderer);
}

void *rd_renderer_create(int width, int height, bool capture_enabled, bool vsync_enabled, const char *capture_dir) {
    rd_renderer *renderer = NULL;

    if (!glfwInit()) {
        fprintf(stderr, "glfwInit failed\n");
        return NULL;
    }

    renderer = (rd_renderer *)calloc(1, sizeof(*renderer));
    if (renderer == NULL) {
        glfwTerminate();
        return NULL;
    }

    renderer->window = create_window_with_fallback(width, height, true);
    if (renderer->window == NULL) {
        fprintf(stderr, "failed to create OpenGL window\n");
        renderer_cleanup(renderer);
        return NULL;
    }

    glfwMakeContextCurrent(renderer->window);
    glfwSwapInterval(vsync_enabled ? 1 : 0);

    renderer->width = width;
    renderer->height = height;
    renderer->capture_enabled = capture_enabled;
    renderer->vsync_enabled = vsync_enabled;
    renderer->sprite_capacity = 2048;
    renderer->title_capacity = 2048;
    renderer->sorted_sprites = (sprite_instance *)calloc(renderer->sprite_capacity, sizeof(sprite_instance));
    renderer->title_sprites = (sprite_instance *)calloc(renderer->title_capacity, sizeof(sprite_instance));

    if (renderer->sorted_sprites == NULL || renderer->title_sprites == NULL) {
        renderer_cleanup(renderer);
        return NULL;
    }

    if (capture_dir != NULL) {
        snprintf(renderer->capture_dir, sizeof(renderer->capture_dir), "%s", capture_dir);
    }
    if (!rd_ensure_directory(renderer->capture_dir)) {
        fprintf(stderr, "failed to create capture directory: %s\n", renderer->capture_dir);
        renderer_cleanup(renderer);
        return NULL;
    }

    glGenVertexArrays(1, &renderer->fullscreen_vao);
    rd_state_apply_scene_defaults();
    glClearColor(0.015f, 0.020f, 0.030f, 1.0f);

    if (!load_programs(renderer)) {
        renderer_cleanup(renderer);
        return NULL;
    }
    if (!rd_particle_geometry_init(&renderer->particle_geometry, renderer->sprite_capacity)) {
        renderer_cleanup(renderer);
        return NULL;
    }
    if (!rd_mesh_geometry_init_hero_placeholder(&renderer->hero_mesh)) {
        renderer_cleanup(renderer);
        return NULL;
    }
    if (!rd_framebuffer_init(&renderer->scene_framebuffer, width, height)) {
        renderer_cleanup(renderer);
        return NULL;
    }

    return renderer;
}

void rd_renderer_destroy(void *opaque_ctx) {
    renderer_cleanup((rd_renderer *)opaque_ctx);
}

void rd_renderer_poll(void *opaque_ctx) {
    rd_renderer *renderer = (rd_renderer *)opaque_ctx;
    if (renderer == NULL) return;

    glfwPollEvents();
    if (glfwGetKey(renderer->window, GLFW_KEY_ESCAPE) == GLFW_PRESS) {
        glfwSetWindowShouldClose(renderer->window, GLFW_TRUE);
    }
}

bool rd_renderer_should_close(void *opaque_ctx) {
    rd_renderer *renderer = (rd_renderer *)opaque_ctx;
    if (renderer == NULL) return true;
    return glfwWindowShouldClose(renderer->window) != 0;
}

void rd_renderer_render(void *opaque_ctx, const frame_params *params, const sprite_instance *sprites, int sprite_count) {
    rd_renderer *renderer = (rd_renderer *)opaque_ctx;
    rd_view_uniforms view;
    size_t count = (sprite_count > 0) ? (size_t)sprite_count : 0u;
    size_t title_count = 0u;

    if (renderer == NULL || params == NULL) return;

    glfwGetFramebufferSize(renderer->window, &renderer->width, &renderer->height);
    if (renderer->width < 1 || renderer->height < 1) return;

    rd_framebuffer_resize(&renderer->scene_framebuffer, renderer->width, renderer->height);
    view = rd_build_view_uniforms(params, renderer->width, renderer->height);

    rd_framebuffer_bind(&renderer->scene_framebuffer);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    draw_background(renderer, &view, params);

    if (count > renderer->sprite_capacity) {
        count = renderer->sprite_capacity;
    }
    if (count > 0u) {
        memcpy(renderer->sorted_sprites, sprites, count * sizeof(sprite_instance));
        qsort(renderer->sorted_sprites, count, sizeof(sprite_instance), sprite_depth_compare);
        rd_state_enable_translucent_blend();
        draw_particles(renderer, &view, renderer->sorted_sprites, count);
    }

    draw_hero(renderer, &view, params);

    if (params->title_alpha > 0.01f) {
        title_count = build_title_overlay(renderer, params->title_alpha);
        draw_particles(renderer, &view, renderer->title_sprites, title_count);
    }

    draw_composite(renderer, &view, params);

    if (renderer->capture_enabled && renderer->capture_dir[0] != '\0') {
        rd_capture_png(renderer);
    }

    glfwSwapBuffers(renderer->window);
    renderer->frame_index += 1;
}
