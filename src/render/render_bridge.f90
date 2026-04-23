module render_bridge
    use iso_c_binding, only: c_bool, c_char, c_float, c_int, c_null_char, c_ptr
    use film_types, only: frame_params, max_sprites, sprite_instance
    implicit none
    private

    ! Thin ISO C binding layer. Fortran owns the film state; C owns GLFW/OpenGL.
    integer, parameter :: c_path_len = 1024

    public :: renderer_create
    public :: renderer_destroy
    public :: renderer_poll
    public :: renderer_render_frame
    public :: renderer_should_close

    interface
        function rd_renderer_create(width, height, capture_enabled, vsync_enabled, capture_dir) bind(C, name="rd_renderer_create")
            import :: c_bool, c_char, c_int, c_ptr
            type(c_ptr) :: rd_renderer_create
            integer(c_int), value :: width
            integer(c_int), value :: height
            logical(c_bool), value :: capture_enabled
            logical(c_bool), value :: vsync_enabled
            character(kind=c_char), intent(in) :: capture_dir(*)
        end function rd_renderer_create

        subroutine rd_renderer_destroy(ctx) bind(C, name="rd_renderer_destroy")
            import :: c_ptr
            type(c_ptr), value :: ctx
        end subroutine rd_renderer_destroy

        subroutine rd_renderer_poll(ctx) bind(C, name="rd_renderer_poll")
            import :: c_ptr
            type(c_ptr), value :: ctx
        end subroutine rd_renderer_poll

        subroutine rd_renderer_render(ctx, params, sprites, sprite_count) bind(C, name="rd_renderer_render")
            import :: c_int, c_ptr, frame_params, sprite_instance
            type(c_ptr), value :: ctx
            type(frame_params), intent(in) :: params
            type(sprite_instance), intent(in) :: sprites(*)
            integer(c_int), value :: sprite_count
        end subroutine rd_renderer_render

        logical(c_bool) function rd_renderer_should_close(ctx) bind(C, name="rd_renderer_should_close")
            import :: c_bool, c_ptr
            type(c_ptr), value :: ctx
        end function rd_renderer_should_close
    end interface

contains

    function renderer_create(width, height, capture_enabled, vsync_enabled, capture_dir) result(ctx)
        integer(c_int), intent(in) :: width
        integer(c_int), intent(in) :: height
        logical, intent(in) :: capture_enabled
        logical, intent(in) :: vsync_enabled
        character(len=*), intent(in) :: capture_dir
        type(c_ptr) :: ctx
        character(kind=c_char, len=c_path_len) :: capture_buf
        logical(c_bool) :: c_capture_enabled
        logical(c_bool) :: c_vsync_enabled

        call to_c_path(capture_dir, capture_buf)
        c_capture_enabled = capture_enabled
        c_vsync_enabled = vsync_enabled
        ctx = rd_renderer_create(width, height, c_capture_enabled, c_vsync_enabled, capture_buf)
    end function renderer_create

    subroutine renderer_destroy(ctx)
        type(c_ptr), intent(in) :: ctx
        call rd_renderer_destroy(ctx)
    end subroutine renderer_destroy

    subroutine renderer_poll(ctx)
        type(c_ptr), intent(in) :: ctx
        call rd_renderer_poll(ctx)
    end subroutine renderer_poll

    subroutine renderer_render_frame(ctx, params, sprites, sprite_count)
        type(c_ptr), intent(in) :: ctx
        type(frame_params), intent(in) :: params
        type(sprite_instance), intent(in) :: sprites(max_sprites)
        integer(c_int), intent(in) :: sprite_count
        call rd_renderer_render(ctx, params, sprites, sprite_count)
    end subroutine renderer_render_frame

    logical function renderer_should_close(ctx)
        type(c_ptr), intent(in) :: ctx
        renderer_should_close = rd_renderer_should_close(ctx)
    end function renderer_should_close

    subroutine to_c_path(src, dst)
        character(len=*), intent(in) :: src
        character(kind=c_char, len=*), intent(out) :: dst
        integer :: i
        integer :: n

        dst = c_null_char
        n = min(len_trim(src), len(dst) - 1)
        do i = 1, n
            dst(i:i) = src(i:i)
        end do
        dst(n + 1:n + 1) = c_null_char
    end subroutine to_c_path

end module render_bridge
