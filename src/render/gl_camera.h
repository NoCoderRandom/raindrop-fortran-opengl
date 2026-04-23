#ifndef RD_GL_CAMERA_H
#define RD_GL_CAMERA_H

#include "renderer_gl_internal.h"

rd_view_uniforms rd_build_view_uniforms(
    const frame_params *params,
    int width,
    int height
);

void rd_apply_view_uniforms(
    const rd_shader_program *program,
    const rd_view_uniforms *view
);

#endif
