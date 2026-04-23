#ifndef RD_GL_FRAMEBUFFER_H
#define RD_GL_FRAMEBUFFER_H

#include <stdbool.h>

#include "renderer_gl_internal.h"

bool rd_framebuffer_init(rd_framebuffer *framebuffer, int width, int height);
bool rd_framebuffer_resize(rd_framebuffer *framebuffer, int width, int height);
void rd_framebuffer_bind(const rd_framebuffer *framebuffer);
void rd_framebuffer_bind_default(int width, int height);
void rd_framebuffer_destroy(rd_framebuffer *framebuffer);

#endif
