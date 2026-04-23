cmake_minimum_required(VERSION 3.20)

project(
    raindrop
    VERSION 0.1.0
    DESCRIPTION "A small cinematic real-time raindrop short in Modern Fortran and OpenGL"
    LANGUAGES C Fortran
)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

set(CMAKE_Fortran_MODULE_DIRECTORY "${CMAKE_BINARY_DIR}/mod")
set(CMAKE_Fortran_FLAGS_DEBUG "-Wall -Wextra -Wimplicit-interface -g -O0")
set(CMAKE_Fortran_FLAGS_RELEASE "-Wall -Wextra -Wimplicit-interface -O3 -DNDEBUG")
set(CMAKE_C_FLAGS_DEBUG "-Wall -Wextra -g -O0")
set(CMAKE_C_FLAGS_RELEASE "-Wall -Wextra -O3 -DNDEBUG")

find_package(OpenGL REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(GLFW REQUIRED glfw3)
pkg_check_modules(LIBPNG REQUIRED libpng)

add_executable(raindrop
    src/main.f90
    src/core/cli_config.f90
    src/core/math_utils.f90
    src/sim/film_types.f90
    src/sim/raindrop_story.f90
    src/render/render_bridge.f90
    src/render/renderer_gl.c
    src/render/gl_shader.c
    src/render/gl_camera.c
    src/render/gl_geometry.c
    src/render/gl_framebuffer.c
    src/render/gl_capture.c
    src/render/gl_state.c
)

target_include_directories(raindrop PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src/render
    ${GLFW_INCLUDE_DIRS}
    ${LIBPNG_INCLUDE_DIRS}
)

target_link_directories(raindrop PRIVATE
    ${GLFW_LIBRARY_DIRS}
    ${LIBPNG_LIBRARY_DIRS}
)

target_link_libraries(raindrop PRIVATE
    ${GLFW_LIBRARIES}
    ${LIBPNG_LIBRARIES}
    OpenGL::GL
    m
)

target_compile_definitions(raindrop PRIVATE
    ${GLFW_CFLAGS_OTHER}
    ${LIBPNG_CFLAGS_OTHER}
)

set_target_properties(raindrop PROPERTIES
    C_STANDARD 11
    Fortran_STANDARD 2018
    Fortran_STANDARD_REQUIRED YES
)
