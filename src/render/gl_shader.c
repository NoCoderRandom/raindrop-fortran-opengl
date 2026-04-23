#include "gl_shader.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *rd_read_text_file(const char *path) {
    char *buffer = NULL;
    FILE *fp = NULL;
    long size;

    fp = fopen(path, "rb");
    if (fp == NULL) {
        fprintf(stderr, "failed to open shader file: %s\n", path);
        return NULL;
    }

    if (fseek(fp, 0L, SEEK_END) != 0) {
        fclose(fp);
        return NULL;
    }

    size = ftell(fp);
    if (size < 0) {
        fclose(fp);
        return NULL;
    }

    if (fseek(fp, 0L, SEEK_SET) != 0) {
        fclose(fp);
        return NULL;
    }

    buffer = (char *)malloc((size_t)size + 1u);
    if (buffer == NULL) {
        fclose(fp);
        return NULL;
    }

    if (fread(buffer, 1u, (size_t)size, fp) != (size_t)size) {
        free(buffer);
        fclose(fp);
        return NULL;
    }

    buffer[size] = '\0';
    fclose(fp);
    return buffer;
}

static GLuint rd_compile_shader(GLenum type, const char *source, const char *label) {
    GLuint shader = glCreateShader(type);
    GLint ok = GL_FALSE;

    glShaderSource(shader, 1, &source, NULL);
    glCompileShader(shader);
    glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);

    if (!ok) {
        GLint log_len = 0;
        char *log = NULL;

        glGetShaderiv(shader, GL_INFO_LOG_LENGTH, &log_len);
        log = (char *)malloc((size_t)log_len + 1u);
        if (log != NULL) {
            glGetShaderInfoLog(shader, log_len, NULL, log);
            fprintf(stderr, "shader compile failed for %s:\n%s\n", label, log);
            free(log);
        }
        glDeleteShader(shader);
        return 0;
    }

    return shader;
}

static void rd_cache_uniform_locations(rd_shader_program *program) {
    program->loc_resolution = glGetUniformLocation(program->program, "u_resolution");
    program->loc_time = glGetUniformLocation(program->program, "u_time");
    program->loc_camera = glGetUniformLocation(program->program, "u_camera");
    program->loc_zoom = glGetUniformLocation(program->program, "u_zoom");
    program->loc_lightning = glGetUniformLocation(program->program, "u_lightning");
    program->loc_storm_mix = glGetUniformLocation(program->program, "u_storm_mix");
    program->loc_fade_alpha = glGetUniformLocation(program->program, "u_fade_alpha");
    program->loc_puddle_level = glGetUniformLocation(program->program, "u_puddle_level");
    program->loc_ripple_center = glGetUniformLocation(program->program, "u_ripple_center");
    program->loc_ripple_radius = glGetUniformLocation(program->program, "u_ripple_radius");
    program->loc_ripple_alpha = glGetUniformLocation(program->program, "u_ripple_alpha");
    program->loc_ripple_thickness = glGetUniformLocation(program->program, "u_ripple_thickness");
    program->loc_fog_density = glGetUniformLocation(program->program, "u_fog_density");
    program->loc_scene_tex = glGetUniformLocation(program->program, "u_scene_tex");
    program->loc_hero_pos = glGetUniformLocation(program->program, "u_hero_pos");
    program->loc_hero_angle = glGetUniformLocation(program->program, "u_hero_angle");
    program->loc_hero_scale = glGetUniformLocation(program->program, "u_hero_scale");
    program->loc_hero_alpha = glGetUniformLocation(program->program, "u_hero_alpha");
    program->loc_hero_highlight = glGetUniformLocation(program->program, "u_hero_highlight");
    program->loc_hero_tail = glGetUniformLocation(program->program, "u_hero_tail");
    program->loc_hero_shear = glGetUniformLocation(program->program, "u_hero_shear");
    program->loc_color_tint = glGetUniformLocation(program->program, "u_color_tint");
}

bool rd_shader_program_load_from_files(
    rd_shader_program *program,
    const char *vertex_path,
    const char *fragment_path
) {
    char *vertex_source = NULL;
    char *fragment_source = NULL;
    GLuint vertex_shader = 0;
    GLuint fragment_shader = 0;
    GLuint linked_program = 0;
    GLint ok = GL_FALSE;

    memset(program, 0, sizeof(*program));
    program->loc_resolution = -1;
    program->loc_time = -1;
    program->loc_camera = -1;
    program->loc_zoom = -1;
    program->loc_lightning = -1;
    program->loc_storm_mix = -1;
    program->loc_fade_alpha = -1;
    program->loc_puddle_level = -1;
    program->loc_ripple_center = -1;
    program->loc_ripple_radius = -1;
    program->loc_ripple_alpha = -1;
    program->loc_ripple_thickness = -1;
    program->loc_fog_density = -1;
    program->loc_scene_tex = -1;
    program->loc_hero_pos = -1;
    program->loc_hero_angle = -1;
    program->loc_hero_scale = -1;
    program->loc_hero_alpha = -1;
    program->loc_hero_highlight = -1;
    program->loc_hero_tail = -1;
    program->loc_hero_shear = -1;
    program->loc_color_tint = -1;

    vertex_source = rd_read_text_file(vertex_path);
    fragment_source = rd_read_text_file(fragment_path);
    if (vertex_source == NULL || fragment_source == NULL) goto fail;

    vertex_shader = rd_compile_shader(GL_VERTEX_SHADER, vertex_source, vertex_path);
    fragment_shader = rd_compile_shader(GL_FRAGMENT_SHADER, fragment_source, fragment_path);
    if (vertex_shader == 0 || fragment_shader == 0) goto fail;

    linked_program = glCreateProgram();
    glAttachShader(linked_program, vertex_shader);
    glAttachShader(linked_program, fragment_shader);
    glLinkProgram(linked_program);
    glGetProgramiv(linked_program, GL_LINK_STATUS, &ok);
    if (!ok) {
        GLint log_len = 0;
        char *log = NULL;

        glGetProgramiv(linked_program, GL_INFO_LOG_LENGTH, &log_len);
        log = (char *)malloc((size_t)log_len + 1u);
        if (log != NULL) {
            glGetProgramInfoLog(linked_program, log_len, NULL, log);
            fprintf(stderr, "program link failed:\n%s\n", log);
            free(log);
        }
        goto fail;
    }

    glDeleteShader(vertex_shader);
    glDeleteShader(fragment_shader);
    free(vertex_source);
    free(fragment_source);

    program->program = linked_program;
    rd_cache_uniform_locations(program);
    return true;

fail:
    if (linked_program != 0) glDeleteProgram(linked_program);
    if (vertex_shader != 0) glDeleteShader(vertex_shader);
    if (fragment_shader != 0) glDeleteShader(fragment_shader);
    free(vertex_source);
    free(fragment_source);
    return false;
}

void rd_shader_program_destroy(rd_shader_program *program) {
    if (program->program != 0) {
        glDeleteProgram(program->program);
    }
    memset(program, 0, sizeof(*program));
}
