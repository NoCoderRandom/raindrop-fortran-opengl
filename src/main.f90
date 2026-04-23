program raindrop_main
    use iso_c_binding, only: c_associated, c_float, c_int, c_ptr
    use cli_config, only: app_config, parse_command_line
    use film_types, only: frame_params, max_sprites, sprite_instance
    use raindrop_story, only: build_film_frame, film_duration_seconds
    use render_bridge, only: renderer_create, renderer_destroy, renderer_poll, renderer_render_frame, renderer_should_close
    implicit none

    type(app_config) :: cfg
    type(frame_params) :: params
    type(sprite_instance) :: sprites(max_sprites)
    type(c_ptr) :: renderer
    integer(c_int) :: sprite_count
    integer(c_int) :: frame_index
    integer(c_int) :: total_frames
    real(c_float) :: t
    real(c_float) :: duration

    call parse_command_line(cfg)

    renderer = renderer_create(cfg%width, cfg%height, cfg%capture, cfg%vsync, trim(cfg%capture_dir))
    if (.not. c_associated(renderer)) stop 1

    duration = film_duration_seconds()
    total_frames = int(duration * real(cfg%fps, c_float))
    frame_index = 0_c_int

    do
        if (renderer_should_close(renderer)) exit

        t = real(frame_index, c_float) / real(cfg%fps, c_float)
        if (cfg%capture .and. t > duration) exit

        call build_film_frame(t, params, sprites, sprite_count)
        call renderer_render_frame(renderer, params, sprites, sprite_count)
        call renderer_poll(renderer)

        frame_index = frame_index + 1
        if (cfg%capture .and. frame_index > total_frames) exit

        if (.not. cfg%once) then
            if (frame_index > total_frames) frame_index = 0_c_int
        end if

        if (cfg%once .and. .not. cfg%capture) then
            if (frame_index > total_frames) exit
        end if
    end do

    call renderer_destroy(renderer)
end program raindrop_main
