#ifndef RD_GL_SHADER_H
#define RD_GL_SHADER_H

#include <stdbool.h>

#include "renderer_gl_internal.h"

bool rd_shader_program_load_from_files(
    rd_shader_program *program,
    const char *vertex_path,
    const char *fragment_path
);

void rd_shader_program_destroy(rd_shader_program *program);

#endif
