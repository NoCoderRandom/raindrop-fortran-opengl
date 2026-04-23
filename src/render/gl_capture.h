#ifndef RD_GL_CAPTURE_H
#define RD_GL_CAPTURE_H

#include <stdbool.h>

#include "renderer_gl_internal.h"

bool rd_ensure_directory(const char *path);
bool rd_capture_png(const rd_renderer *renderer);

#endif
