#include "gl_capture.h"

#include <errno.h>
#include <png.h>
#include <setjmp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>

bool rd_ensure_directory(const char *path) {
    if (path == NULL || path[0] == '\0') return true;
    if (mkdir(path, 0755) == 0) return true;
    if (errno == EEXIST) return true;
    return false;
}

bool rd_capture_png(const rd_renderer *renderer) {
    unsigned char *pixels = NULL;
    png_bytep *rows = NULL;
    png_structp png = NULL;
    png_infop info = NULL;
    FILE *fp = NULL;
    char path[1400];
    size_t stride = (size_t)renderer->width * 4u;
    int y;

    snprintf(
        path,
        sizeof(path),
        "%s/frame_%05d.png",
        renderer->capture_dir,
        renderer->frame_index
    );

    pixels = (unsigned char *)malloc((size_t)renderer->height * stride);
    if (pixels == NULL) return false;

    glPixelStorei(GL_PACK_ALIGNMENT, 1);
    glReadBuffer(GL_BACK);
    glReadPixels(
        0,
        0,
        renderer->width,
        renderer->height,
        GL_RGBA,
        GL_UNSIGNED_BYTE,
        pixels
    );

    fp = fopen(path, "wb");
    if (fp == NULL) {
        free(pixels);
        return false;
    }

    png = png_create_write_struct(PNG_LIBPNG_VER_STRING, NULL, NULL, NULL);
    info = png_create_info_struct(png);
    if (png == NULL || info == NULL) {
        if (png != NULL) png_destroy_write_struct(&png, NULL);
        fclose(fp);
        free(pixels);
        return false;
    }

    if (setjmp(png_jmpbuf(png))) {
        png_destroy_write_struct(&png, &info);
        fclose(fp);
        free(rows);
        free(pixels);
        return false;
    }

    rows = (png_bytep *)malloc((size_t)renderer->height * sizeof(png_bytep));
    if (rows == NULL) {
        png_destroy_write_struct(&png, &info);
        fclose(fp);
        free(pixels);
        return false;
    }

    for (y = 0; y < renderer->height; ++y) {
        rows[y] = pixels + (size_t)(renderer->height - 1 - y) * stride;
    }

    png_init_io(png, fp);
    png_set_IHDR(
        png,
        info,
        (png_uint_32)renderer->width,
        (png_uint_32)renderer->height,
        8,
        PNG_COLOR_TYPE_RGBA,
        PNG_INTERLACE_NONE,
        PNG_COMPRESSION_TYPE_DEFAULT,
        PNG_FILTER_TYPE_DEFAULT
    );
    png_write_info(png, info);
    png_write_image(png, rows);
    png_write_end(png, NULL);

    png_destroy_write_struct(&png, &info);
    fclose(fp);
    free(rows);
    free(pixels);
    return true;
}
