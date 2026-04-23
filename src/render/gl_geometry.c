#include "gl_geometry.h"

#include <string.h>

bool rd_particle_geometry_init(rd_particle_geometry *geometry, size_t capacity) {
    memset(geometry, 0, sizeof(*geometry));
    geometry->capacity = capacity;

    glGenVertexArrays(1, &geometry->vao);
    glGenBuffers(1, &geometry->instance_vbo);
    glBindVertexArray(geometry->vao);
    glBindBuffer(GL_ARRAY_BUFFER, geometry->instance_vbo);
    glBufferData(
        GL_ARRAY_BUFFER,
        (GLsizeiptr)(capacity * sizeof(sprite_instance)),
        NULL,
        GL_DYNAMIC_DRAW
    );

    glEnableVertexAttribArray(0);
    glVertexAttribPointer(
        0,
        4,
        GL_FLOAT,
        GL_FALSE,
        sizeof(sprite_instance),
        (void *)offsetof(sprite_instance, x)
    );
    glVertexAttribDivisor(0, 1);

    glEnableVertexAttribArray(1);
    glVertexAttribPointer(
        1,
        4,
        GL_FLOAT,
        GL_FALSE,
        sizeof(sprite_instance),
        (void *)offsetof(sprite_instance, sx)
    );
    glVertexAttribDivisor(1, 1);

    glEnableVertexAttribArray(2);
    glVertexAttribPointer(
        2,
        4,
        GL_FLOAT,
        GL_FALSE,
        sizeof(sprite_instance),
        (void *)offsetof(sprite_instance, r)
    );
    glVertexAttribDivisor(2, 1);

    glEnableVertexAttribArray(3);
    glVertexAttribPointer(
        3,
        4,
        GL_FLOAT,
        GL_FALSE,
        sizeof(sprite_instance),
        (void *)offsetof(sprite_instance, emissive)
    );
    glVertexAttribDivisor(3, 1);

    glBindVertexArray(0);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
    return geometry->vao != 0 && geometry->instance_vbo != 0;
}

void rd_particle_geometry_destroy(rd_particle_geometry *geometry) {
    if (geometry->instance_vbo != 0) {
        glDeleteBuffers(1, &geometry->instance_vbo);
    }
    if (geometry->vao != 0) {
        glDeleteVertexArrays(1, &geometry->vao);
    }
    memset(geometry, 0, sizeof(*geometry));
}

void rd_particle_geometry_upload(
    const rd_particle_geometry *geometry,
    const sprite_instance *instances,
    size_t count
) {
    glBindBuffer(GL_ARRAY_BUFFER, geometry->instance_vbo);
    glBufferSubData(
        GL_ARRAY_BUFFER,
        0,
        (GLsizeiptr)(count * sizeof(sprite_instance)),
        instances
    );
    glBindBuffer(GL_ARRAY_BUFFER, 0);
}

void rd_particle_geometry_draw(
    const rd_particle_geometry *geometry,
    size_t count
) {
    glBindVertexArray(geometry->vao);
    glDrawArraysInstanced(GL_TRIANGLES, 0, 6, (GLsizei)count);
    glBindVertexArray(0);
}

bool rd_mesh_geometry_init(
    rd_mesh_geometry *geometry,
    const float *vertices,
    size_t vertex_float_count,
    const uint16_t *indices,
    size_t index_count
) {
    memset(geometry, 0, sizeof(*geometry));

    glGenVertexArrays(1, &geometry->vao);
    glGenBuffers(1, &geometry->vbo);
    glGenBuffers(1, &geometry->ebo);

    glBindVertexArray(geometry->vao);

    glBindBuffer(GL_ARRAY_BUFFER, geometry->vbo);
    glBufferData(
        GL_ARRAY_BUFFER,
        (GLsizeiptr)(vertex_float_count * sizeof(float)),
        vertices,
        GL_STATIC_DRAW
    );

    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, geometry->ebo);
    glBufferData(
        GL_ELEMENT_ARRAY_BUFFER,
        (GLsizeiptr)(index_count * sizeof(uint16_t)),
        indices,
        GL_STATIC_DRAW
    );

    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), (void *)0);

    glEnableVertexAttribArray(1);
    glVertexAttribPointer(
        1,
        2,
        GL_FLOAT,
        GL_FALSE,
        4 * sizeof(float),
        (void *)(2 * sizeof(float))
    );

    glBindVertexArray(0);
    geometry->index_count = (GLsizei)index_count;
    return geometry->vao != 0 && geometry->vbo != 0 && geometry->ebo != 0;
}

bool rd_mesh_geometry_init_hero_placeholder(rd_mesh_geometry *geometry) {
    static const float vertices[] = {
        -1.00f, -1.25f, -1.00f, -1.25f,
         1.00f, -1.25f,  1.00f, -1.25f,
         1.00f,  1.25f,  1.00f,  1.25f,
        -1.00f,  1.25f, -1.00f,  1.25f
    };

    static const uint16_t indices[] = {
        0, 1, 2,
        0, 2, 3
    };

    return rd_mesh_geometry_init(
        geometry,
        vertices,
        sizeof(vertices) / sizeof(vertices[0]),
        indices,
        sizeof(indices) / sizeof(indices[0])
    );
}

void rd_mesh_geometry_destroy(rd_mesh_geometry *geometry) {
    if (geometry->ebo != 0) {
        glDeleteBuffers(1, &geometry->ebo);
    }
    if (geometry->vbo != 0) {
        glDeleteBuffers(1, &geometry->vbo);
    }
    if (geometry->vao != 0) {
        glDeleteVertexArrays(1, &geometry->vao);
    }
    memset(geometry, 0, sizeof(*geometry));
}

void rd_mesh_geometry_draw(const rd_mesh_geometry *geometry) {
    glBindVertexArray(geometry->vao);
    glDrawElements(GL_TRIANGLES, geometry->index_count, GL_UNSIGNED_SHORT, 0);
    glBindVertexArray(0);
}
