#include "gl_framebuffer.h"

#include <string.h>

static void rd_framebuffer_allocate_storage(rd_framebuffer *framebuffer) {
    glBindTexture(GL_TEXTURE_2D, framebuffer->color_tex);
    glTexImage2D(
        GL_TEXTURE_2D,
        0,
        GL_RGBA8,
        framebuffer->width,
        framebuffer->height,
        0,
        GL_RGBA,
        GL_UNSIGNED_BYTE,
        NULL
    );
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);

    glBindRenderbuffer(GL_RENDERBUFFER, framebuffer->depth_rbo);
    glRenderbufferStorage(
        GL_RENDERBUFFER,
        GL_DEPTH24_STENCIL8,
        framebuffer->width,
        framebuffer->height
    );

    glBindFramebuffer(GL_FRAMEBUFFER, framebuffer->fbo);
    glFramebufferTexture2D(
        GL_FRAMEBUFFER,
        GL_COLOR_ATTACHMENT0,
        GL_TEXTURE_2D,
        framebuffer->color_tex,
        0
    );
    glFramebufferRenderbuffer(
        GL_FRAMEBUFFER,
        GL_DEPTH_STENCIL_ATTACHMENT,
        GL_RENDERBUFFER,
        framebuffer->depth_rbo
    );
}

bool rd_framebuffer_init(rd_framebuffer *framebuffer, int width, int height) {
    memset(framebuffer, 0, sizeof(*framebuffer));

    if (width < 1) width = 1;
    if (height < 1) height = 1;
    framebuffer->width = width;
    framebuffer->height = height;

    glGenFramebuffers(1, &framebuffer->fbo);
    glGenTextures(1, &framebuffer->color_tex);
    glGenRenderbuffers(1, &framebuffer->depth_rbo);
    rd_framebuffer_allocate_storage(framebuffer);

    if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) {
        rd_framebuffer_destroy(framebuffer);
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        return false;
    }

    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glBindTexture(GL_TEXTURE_2D, 0);
    glBindRenderbuffer(GL_RENDERBUFFER, 0);
    return true;
}

bool rd_framebuffer_resize(rd_framebuffer *framebuffer, int width, int height) {
    GLenum status;

    if (width < 1) width = 1;
    if (height < 1) height = 1;

    if (framebuffer->width == width && framebuffer->height == height) {
        return true;
    }

    framebuffer->width = width;
    framebuffer->height = height;
    rd_framebuffer_allocate_storage(framebuffer);
    status = glCheckFramebufferStatus(GL_FRAMEBUFFER);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glBindTexture(GL_TEXTURE_2D, 0);
    glBindRenderbuffer(GL_RENDERBUFFER, 0);
    return status == GL_FRAMEBUFFER_COMPLETE;
}

void rd_framebuffer_bind(const rd_framebuffer *framebuffer) {
    glBindFramebuffer(GL_FRAMEBUFFER, framebuffer->fbo);
    glViewport(0, 0, framebuffer->width, framebuffer->height);
}

void rd_framebuffer_bind_default(int width, int height) {
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glViewport(0, 0, width, height);
}

void rd_framebuffer_destroy(rd_framebuffer *framebuffer) {
    if (framebuffer->depth_rbo != 0) {
        glDeleteRenderbuffers(1, &framebuffer->depth_rbo);
    }
    if (framebuffer->color_tex != 0) {
        glDeleteTextures(1, &framebuffer->color_tex);
    }
    if (framebuffer->fbo != 0) {
        glDeleteFramebuffers(1, &framebuffer->fbo);
    }
    memset(framebuffer, 0, sizeof(*framebuffer));
}
