#include "gl_camera.h"

rd_view_uniforms rd_build_view_uniforms(
    const frame_params *params,
    int width,
    int height
) {
    rd_view_uniforms view;
    int safe_height = (height > 0) ? height : 1;

    view.resolution_x = (float)width;
    view.resolution_y = (float)height;
    view.time = params->time;
    view.camera_x = params->camera_x;
    view.camera_y = params->camera_y;
    view.zoom = params->zoom;
    view.aspect = (float)width / (float)safe_height;
    return view;
}

void rd_apply_view_uniforms(
    const rd_shader_program *program,
    const rd_view_uniforms *view
) {
    glUseProgram(program->program);

    if (program->loc_resolution >= 0) {
        glUniform2f(program->loc_resolution, view->resolution_x, view->resolution_y);
    }
    if (program->loc_time >= 0) {
        glUniform1f(program->loc_time, view->time);
    }
    if (program->loc_camera >= 0) {
        glUniform2f(program->loc_camera, view->camera_x, view->camera_y);
    }
    if (program->loc_zoom >= 0) {
        glUniform1f(program->loc_zoom, view->zoom);
    }
}
