#ifndef RD_GL_GEOMETRY_H
#define RD_GL_GEOMETRY_H

#include <stdbool.h>

#include "renderer_gl_internal.h"

bool rd_particle_geometry_init(rd_particle_geometry *geometry, size_t capacity);
void rd_particle_geometry_destroy(rd_particle_geometry *geometry);
void rd_particle_geometry_upload(
    const rd_particle_geometry *geometry,
    const sprite_instance *instances,
    size_t count
);
void rd_particle_geometry_draw(
    const rd_particle_geometry *geometry,
    size_t count
);

bool rd_mesh_geometry_init(
    rd_mesh_geometry *geometry,
    const float *vertices,
    size_t vertex_float_count,
    const uint16_t *indices,
    size_t index_count
);

bool rd_mesh_geometry_init_hero_placeholder(rd_mesh_geometry *geometry);
void rd_mesh_geometry_destroy(rd_mesh_geometry *geometry);
void rd_mesh_geometry_draw(const rd_mesh_geometry *geometry);

#endif
