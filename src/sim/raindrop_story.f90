module raindrop_story
    use iso_c_binding, only: c_float, c_int
    use math_utils, only: clampf, fractf, lerpf, pi_f, saturatef, smoothstepf, tau_f
    use film_types, only: frame_params, max_sprites, sprite_instance
    implicit none
    private

    ! Narrative timing for the complete short: formation, descent, impact, and fade.
    real(c_float), parameter :: formation_end_t = 2.2_c_float
    real(c_float), parameter :: impact_t = 10.9_c_float
    real(c_float), parameter :: film_end_t = 14.0_c_float
    real(c_float), parameter :: puddle_y = 0.0_c_float
    real(c_float), parameter :: impact_x = 0.58_c_float
    integer, parameter :: merge_event_count = 6
    integer, parameter :: split_event_count = 4
    real(c_float), parameter :: merge_approach_t = 0.62_c_float
    real(c_float), parameter :: merge_pulse_life_t = 0.50_c_float
    real(c_float), parameter :: split_life_t = 0.88_c_float
    real(c_float), parameter :: merge_times(merge_event_count) = [ &
        0.52_c_float, 1.08_c_float, 1.70_c_float, &
        3.42_c_float, 5.72_c_float, 8.34_c_float &
    ]
    real(c_float), parameter :: merge_gains(merge_event_count) = [ &
        0.007_c_float, 0.009_c_float, 0.012_c_float, &
        0.006_c_float, 0.007_c_float, 0.006_c_float &
    ]
    real(c_float), parameter :: merge_sides(merge_event_count) = [ &
        -1.0_c_float, 1.0_c_float, -1.0_c_float, &
        1.0_c_float, -1.0_c_float, 1.0_c_float &
    ]
    real(c_float), parameter :: merge_lateral(merge_event_count) = [ &
        3.2_c_float, 4.1_c_float, 3.6_c_float, &
        5.4_c_float, 4.8_c_float, 4.2_c_float &
    ]
    real(c_float), parameter :: merge_tail(merge_event_count) = [ &
        2.0_c_float, 2.7_c_float, 2.2_c_float, &
        3.5_c_float, 3.1_c_float, 2.8_c_float &
    ]
    real(c_float), parameter :: split_times(split_event_count) = [ &
        3.76_c_float, 5.96_c_float, 7.24_c_float, 9.08_c_float &
    ]
    real(c_float), parameter :: split_sides(split_event_count) = [ &
        -1.0_c_float, 1.0_c_float, -1.0_c_float, 1.0_c_float &
    ]

    public :: build_film_frame
    public :: film_duration_seconds

contains

    pure real(c_float) function film_duration_seconds()
        film_duration_seconds = film_end_t
    end function film_duration_seconds

    subroutine build_film_frame(t_in, params, sprites, sprite_count)
        real(c_float), intent(in) :: t_in
        type(frame_params), intent(out) :: params
        type(sprite_instance), intent(out) :: sprites(max_sprites)
        integer(c_int), intent(out) :: sprite_count
        real(c_float) :: t
        real(c_float) :: hero_x
        real(c_float) :: hero_y
        real(c_float) :: hero_depth
        real(c_float) :: hero_size
        real(c_float) :: hero_angle
        real(c_float) :: prev_x
        real(c_float) :: prev_y
        real(c_float) :: next_x
        real(c_float) :: next_y
        real(c_float) :: prev_depth
        real(c_float) :: next_depth
        real(c_float) :: prev_size
        real(c_float) :: next_size
        real(c_float) :: fall_blend
        real(c_float) :: impact_blend
        real(c_float) :: post_impact
        real(c_float) :: hero_alpha
        real(c_float) :: hero_wind_offset
        real(c_float) :: velocity_x
        real(c_float) :: velocity_y
        real(c_float) :: hero_speed
        real(c_float) :: hero_speed_n
        real(c_float) :: hero_shear
        real(c_float) :: wind_change
        real(c_float) :: merge_pulse
        real(c_float) :: split_activity
        real(c_float) :: lean_amount
        integer :: i

        t = clampf(t_in, 0.0_c_float, film_end_t)
        sprite_count = 0_c_int
        sprites = sprite_instance()

        call hero_sample(t, hero_x, hero_y, hero_depth, hero_size)
        call hero_sample(max(0.0_c_float, t - 0.04_c_float), prev_x, prev_y, prev_depth, prev_size)
        call hero_sample(min(impact_t, t + 0.04_c_float), next_x, next_y, next_depth, next_size)

        hero_wind_offset = wind_offset_at(t)
        velocity_x = next_x - prev_x
        velocity_y = next_y - prev_y
        hero_speed = sqrt(velocity_x * velocity_x + velocity_y * velocity_y) / 0.08_c_float
        hero_speed_n = smoothstepf(0.03_c_float, 0.22_c_float, hero_speed)
        wind_change = abs( &
            wind_offset_at(min(impact_t, t + 0.06_c_float)) - &
            wind_offset_at(max(0.0_c_float, t - 0.06_c_float)) &
        )
        merge_pulse = merge_pulse_at(t)
        split_activity = split_activity_at(t)

        fall_blend = smoothstepf(formation_end_t - 0.2_c_float, impact_t - 0.8_c_float, t)
        impact_blend = smoothstepf(impact_t - 0.85_c_float, impact_t + 0.25_c_float, t)
        lean_amount = fall_blend * (1.0_c_float - 0.55_c_float * impact_blend)
        hero_angle = -pi_f + lean_amount * ( &
            0.060_c_float * sin(t * 0.72_c_float + 0.35_c_float) + &
            0.018_c_float * sin(t * 1.28_c_float + 1.10_c_float) &
        )
        post_impact = max(0.0_c_float, t - impact_t)
        hero_alpha = 1.0_c_float - smoothstepf(impact_t - 0.03_c_float, impact_t + 0.05_c_float, t)
        hero_shear = fall_blend * &
            smoothstepf(0.012_c_float, 0.11_c_float, abs(velocity_x) * 1.8_c_float + wind_change * 0.38_c_float)
        hero_shear = saturatef(hero_shear + 0.18_c_float * split_activity)

        params%time = t
        params%camera_x = hero_x - hero_wind_offset * lerpf(0.18_c_float, 0.92_c_float, fall_blend) - &
            velocity_x * lerpf(1.2_c_float, 2.1_c_float, fall_blend)
        params%camera_y = hero_y + lerpf(-0.62_c_float, 0.42_c_float, fall_blend) - &
            velocity_y * lerpf(1.5_c_float, 3.8_c_float, fall_blend)
        params%zoom = lerpf(0.32_c_float, 0.46_c_float, impact_blend)
        params%lightning = lightning_at(t) + 0.35_c_float * exp(-post_impact * 10.0_c_float)
        params%storm_mix = lerpf(1.0_c_float, 0.58_c_float, smoothstepf(11.6_c_float, 13.4_c_float, t))
        params%fade_alpha = smoothstepf(13.05_c_float, film_end_t, t)
        params%puddle_level = puddle_y
        params%ripple_x = impact_x
        params%ripple_y = puddle_y + 0.03_c_float
        params%ripple_radius = 0.05_c_float + post_impact * 0.33_c_float
        params%ripple_alpha = exp(-post_impact * 1.7_c_float) * smoothstepf(impact_t, impact_t + 0.18_c_float, t)
        params%ripple_thickness = lerpf(0.010_c_float, 0.028_c_float, smoothstepf(impact_t, impact_t + 1.8_c_float, t))
        params%title_alpha = smoothstepf(11.85_c_float, 12.6_c_float, t) * (1.0_c_float - smoothstepf(13.55_c_float, film_end_t, t))
        params%fog_density = lerpf(0.40_c_float, 0.18_c_float, smoothstepf(11.2_c_float, 13.6_c_float, t)) + &
            0.05_c_float * (1.0_c_float - fall_blend)
        params%hero_x = hero_x
        params%hero_y = hero_y
        params%hero_depth = hero_depth
        params%hero_angle = hero_angle
        params%hero_scale = hero_size
        params%hero_alpha = hero_alpha
        params%hero_highlight = lerpf(0.44_c_float, 0.86_c_float, fall_blend) + &
            0.18_c_float * params%lightning + 0.10_c_float * hero_speed_n + 0.28_c_float * merge_pulse
        params%hero_tail = lerpf(0.24_c_float, 1.00_c_float, hero_speed_n)
        params%hero_shear = hero_shear

        call add_background_rain(t, sprites, sprite_count)
        call add_mid_field_rain(t, sprites, sprite_count)
        call add_near_field_passes(t, sprites, sprite_count)
        call add_merge_events(t, hero_x, hero_y, hero_size, hero_angle, sprites, sprite_count)
        call add_hero_trail(t, hero_x, hero_y, hero_size, hero_angle, hero_speed_n, hero_shear, sprites, sprite_count)
        call add_split_events(t, hero_x, hero_y, hero_size, hero_angle, hero_speed_n, sprites, sprite_count)
        call add_splash(t, sprites, sprite_count)

        do i = int(sprite_count) + 1, max_sprites
            sprites(i) = sprite_instance()
        end do
    end subroutine build_film_frame

    subroutine add_background_rain(t, sprites, count)
        real(c_float), intent(in) :: t
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: seed_a
        real(c_float) :: seed_b
        real(c_float) :: depth_n
        real(c_float) :: depth
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: wrap_h
        real(c_float) :: speed
        real(c_float) :: phase
        real(c_float) :: alpha
        real(c_float) :: size_x
        real(c_float) :: size_y
        real(c_float) :: angle

        do i = 1, 120
            seed_a = hash01(13 * i + 7)
            seed_b = hash01(17 * i + 11)
            depth_n = hash01(29 * i + 5)
            depth = lerpf(-0.8_c_float, 1.35_c_float, depth_n)
            speed = lerpf(3.0_c_float, 8.6_c_float, 1.0_c_float - depth_n) + 0.4_c_float * seed_a
            wrap_h = 10.0_c_float + 2.8_c_float * depth_n
            phase = modulo(t * speed + seed_b * wrap_h, wrap_h)
            y = 8.8_c_float - phase
            x = lerpf(-5.6_c_float, 5.6_c_float, seed_a) + 0.55_c_float * sin(0.65_c_float * t + seed_b * tau_f)
            size_x = lerpf(0.012_c_float, 0.024_c_float, 1.0_c_float - depth_n)
            size_y = size_x * lerpf(4.8_c_float, 8.0_c_float, 1.0_c_float - depth_n)
            angle = -0.23_c_float + 0.06_c_float * sin(seed_b * 9.0_c_float + t * 0.9_c_float)
            alpha = lerpf(0.10_c_float, 0.34_c_float, 1.0_c_float - depth_n) * &
                (0.55_c_float + 0.45_c_float * smoothstepf(0.0_c_float, 6.0_c_float, y))

            call push_sprite(sprites, count, x, y, depth, angle, size_x, size_y, 0.18_c_float, 0.0_c_float, &
                0.73_c_float, 0.79_c_float, 0.90_c_float, alpha, 0.25_c_float, 0.0_c_float)
        end do
    end subroutine add_background_rain

    subroutine add_mid_field_rain(t, sprites, count)
        real(c_float), intent(in) :: t
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: seed_a
        real(c_float) :: seed_b
        real(c_float) :: depth_n
        real(c_float) :: depth
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: wrap_h
        real(c_float) :: speed
        real(c_float) :: phase
        real(c_float) :: alpha
        real(c_float) :: size_x
        real(c_float) :: size_y
        real(c_float) :: angle

        do i = 1, 42
            seed_a = hash01(401 * i + 13)
            seed_b = hash01(457 * i + 29)
            depth_n = hash01(503 * i + 31)
            depth = lerpf(-0.20_c_float, 0.70_c_float, depth_n)
            speed = lerpf(4.6_c_float, 8.2_c_float, 1.0_c_float - depth_n) + 0.7_c_float * seed_a
            wrap_h = 9.4_c_float + 2.2_c_float * depth_n
            phase = modulo(t * speed + seed_b * wrap_h, wrap_h)
            y = 8.7_c_float - phase
            x = lerpf(-4.2_c_float, 4.2_c_float, seed_a) + &
                0.85_c_float * sin(0.92_c_float * t + seed_b * 12.0_c_float) + 0.25_c_float * wind_offset_at(t)
            size_x = lerpf(0.016_c_float, 0.030_c_float, 1.0_c_float - depth_n)
            size_y = size_x * lerpf(6.5_c_float, 9.8_c_float, 1.0_c_float - depth_n)
            angle = -0.28_c_float + 0.09_c_float * sin(seed_a * 8.0_c_float + t * 1.3_c_float)
            alpha = lerpf(0.10_c_float, 0.24_c_float, 1.0_c_float - depth_n) * &
                (0.45_c_float + 0.55_c_float * smoothstepf(0.0_c_float, 5.6_c_float, y))

            call push_sprite(sprites, count, x, y, depth, angle, size_x, size_y, 0.16_c_float, 2.0_c_float, &
                0.78_c_float, 0.83_c_float, 0.92_c_float, alpha, 0.28_c_float, 0.26_c_float)
        end do
    end subroutine add_mid_field_rain

    subroutine add_near_field_passes(t, sprites, count)
        real(c_float), intent(in) :: t
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: seed
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: speed
        real(c_float) :: phase
        real(c_float) :: alpha
        real(c_float) :: angle

        do i = 1, 24
            seed = hash01(101 * i + 19)
            speed = lerpf(4.8_c_float, 10.5_c_float, seed)
            phase = modulo(t * speed + seed * 12.0_c_float, 11.5_c_float)
            y = 9.3_c_float - phase
            x = lerpf(-2.4_c_float, 2.4_c_float, seed) + 0.85_c_float * sin(t * 0.7_c_float + seed * 12.0_c_float)
            angle = -0.33_c_float + 0.10_c_float * sin(seed * 7.0_c_float + t * 1.4_c_float)
            alpha = 0.16_c_float + 0.18_c_float * sin(seed * 31.0_c_float + t * 3.5_c_float) ** 2

            call push_sprite(sprites, count, x, y, -1.2_c_float, angle, 0.030_c_float, 0.30_c_float, 0.12_c_float, &
                0.0_c_float, 0.85_c_float, 0.88_c_float, 0.95_c_float, alpha, 0.40_c_float, 0.0_c_float)
        end do
    end subroutine add_near_field_passes

    subroutine add_merge_events(t, hero_x, hero_y, hero_size, hero_angle, sprites, count)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: hero_x
        real(c_float), intent(in) :: hero_y
        real(c_float), intent(in) :: hero_size
        real(c_float), intent(in) :: hero_angle
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: age
        real(c_float) :: event_t
        real(c_float) :: approach
        real(c_float) :: pulse
        real(c_float) :: strength
        real(c_float) :: side_sign
        real(c_float) :: side_dx
        real(c_float) :: side_dy
        real(c_float) :: tail_dx
        real(c_float) :: tail_dy
        real(c_float) :: lateral_span
        real(c_float) :: tail_span
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: mid_x
        real(c_float) :: mid_y
        real(c_float) :: dist
        real(c_float) :: angle
        real(c_float) :: alpha
        real(c_float) :: trail_alpha

        if (t >= impact_t) return

        tail_dx = sin(hero_angle)
        tail_dy = -cos(hero_angle)
        side_dx = cos(hero_angle)
        side_dy = sin(hero_angle)

        do i = 1, merge_event_count
            event_t = merge_times(i)
            age = t - event_t
            if (age < -merge_approach_t .or. age > merge_pulse_life_t) cycle

            strength = saturatef(merge_gains(i) * 82.0_c_float)
            side_sign = merge_sides(i)

            if (age < 0.0_c_float) then
                approach = smoothstepf(-merge_approach_t, 0.0_c_float, age)
                lateral_span = hero_size * merge_lateral(i)
                tail_span = hero_size * merge_tail(i)
                x = hero_x + side_dx * side_sign * lateral_span * (1.0_c_float - approach) + &
                    tail_dx * tail_span * (1.0_c_float - approach)
                y = hero_y + side_dy * side_sign * lateral_span * (1.0_c_float - approach) + &
                    tail_dy * tail_span * (1.0_c_float - approach)
                x = x + side_dx * side_sign * hero_size * 0.12_c_float * sin(approach * pi_f)
                y = y + side_dy * side_sign * hero_size * 0.08_c_float * sin(approach * pi_f)
                angle = atan2(hero_y - y, hero_x - x) - 0.5_c_float * pi_f
                alpha = smoothstepf(-merge_approach_t, -merge_approach_t + 0.16_c_float, age) * &
                    (1.0_c_float - smoothstepf(-0.08_c_float, 0.0_c_float, age))

                call push_sprite(sprites, count, x, y, 0.06_c_float + 0.01_c_float * real(i, c_float), angle, &
                    hero_size * lerpf(0.18_c_float, 0.29_c_float, approach), &
                    hero_size * lerpf(0.28_c_float, 0.46_c_float, approach), 0.16_c_float, 1.0_c_float, &
                    0.90_c_float, 0.94_c_float, 1.00_c_float, alpha * (0.46_c_float + 0.36_c_float * strength), &
                    0.54_c_float + 0.28_c_float * strength, lerpf(0.12_c_float, 0.58_c_float, approach))

                trail_alpha = alpha * smoothstepf(0.38_c_float, 0.88_c_float, approach) * 0.28_c_float
                if (trail_alpha > 0.01_c_float) then
                    mid_x = 0.5_c_float * (x + hero_x)
                    mid_y = 0.5_c_float * (y + hero_y)
                    dist = sqrt((hero_x - x) * (hero_x - x) + (hero_y - y) * (hero_y - y))
                    call push_sprite(sprites, count, mid_x, mid_y, 0.08_c_float, angle, &
                        hero_size * 0.050_c_float, max(hero_size * 0.24_c_float, dist * 0.42_c_float), &
                        0.18_c_float, 2.0_c_float, 0.82_c_float, 0.90_c_float, 1.00_c_float, trail_alpha, &
                        0.42_c_float, 0.36_c_float)
                end if
            else
                pulse = exp(-age * 5.6_c_float) * &
                    (1.0_c_float - smoothstepf(merge_pulse_life_t * 0.60_c_float, merge_pulse_life_t, age))

                if (pulse > 0.012_c_float) then
                    call push_sprite(sprites, count, hero_x, hero_y, 0.04_c_float, hero_angle, &
                        hero_size * (1.16_c_float + age * 2.1_c_float), &
                        hero_size * (1.00_c_float + age * 1.7_c_float), 0.30_c_float, 3.0_c_float, &
                        0.76_c_float, 0.88_c_float, 1.00_c_float, pulse * strength * 0.22_c_float, &
                        0.78_c_float, 0.0_c_float)

                    call push_sprite(sprites, count, &
                        hero_x - side_dx * side_sign * hero_size * (0.36_c_float + age), &
                        hero_y - side_dy * side_sign * hero_size * (0.36_c_float + age), &
                        0.03_c_float, hero_angle, hero_size * 0.055_c_float, hero_size * 0.10_c_float, &
                        0.12_c_float, 0.0_c_float, 0.96_c_float, 0.98_c_float, 1.00_c_float, &
                        pulse * strength * 0.38_c_float, 0.82_c_float, 0.0_c_float)
                end if
            end if
        end do
    end subroutine add_merge_events

    subroutine add_hero_trail(t, hero_x, hero_y, hero_size, hero_angle, hero_speed_n, hero_shear, sprites, count)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: hero_x
        real(c_float), intent(in) :: hero_y
        real(c_float), intent(in) :: hero_size
        real(c_float), intent(in) :: hero_angle
        real(c_float), intent(in) :: hero_speed_n
        real(c_float), intent(in) :: hero_shear
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: age
        real(c_float) :: sample_t
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: depth
        real(c_float) :: size
        real(c_float) :: jitter_x
        real(c_float) :: jitter_y
        real(c_float) :: alpha
        real(c_float) :: tail_dx
        real(c_float) :: tail_dy
        real(c_float) :: side_dx
        real(c_float) :: side_dy
        real(c_float) :: seed_a
        real(c_float) :: seed_b
        real(c_float) :: lateral
        real(c_float) :: trail_len

        if (t <= formation_end_t + 0.12_c_float) return

        tail_dx = sin(hero_angle)
        tail_dy = -cos(hero_angle)
        side_dx = cos(hero_angle)
        side_dy = sin(hero_angle)
        trail_len = lerpf(0.80_c_float, 1.55_c_float, hero_speed_n)

        call push_sprite(sprites, count, hero_x + tail_dx * hero_size * 0.30_c_float, &
            hero_y + tail_dy * hero_size * 0.32_c_float, 0.08_c_float, hero_angle, &
            hero_size * lerpf(0.32_c_float, 0.38_c_float, hero_speed_n), hero_size * (2.20_c_float + 1.80_c_float * trail_len), &
            0.14_c_float, 2.0_c_float, 0.88_c_float, 0.92_c_float, 0.99_c_float, &
            lerpf(0.10_c_float, 0.20_c_float, hero_speed_n), 0.42_c_float, lerpf(0.36_c_float, 0.70_c_float, hero_speed_n))

        call push_sprite(sprites, count, hero_x + tail_dx * hero_size * 0.65_c_float, &
            hero_y + tail_dy * hero_size * 0.82_c_float, 0.12_c_float, hero_angle, &
            hero_size * lerpf(0.18_c_float, 0.24_c_float, hero_speed_n), hero_size * (2.80_c_float + 2.10_c_float * trail_len), &
            0.18_c_float, 2.0_c_float, 0.84_c_float, 0.89_c_float, 0.97_c_float, &
            lerpf(0.055_c_float, 0.13_c_float, hero_speed_n), 0.26_c_float, lerpf(0.42_c_float, 0.76_c_float, hero_speed_n))

        do i = 1, 22
            age = 0.045_c_float * real(i, c_float)
            sample_t = t - age
            if (sample_t <= formation_end_t .or. sample_t >= impact_t) cycle

            call hero_sample(sample_t, x, y, depth, size)
            jitter_x = (hash01(71 * i + 3) - 0.5_c_float) * (0.04_c_float + age * 0.08_c_float)
            jitter_y = age * (1.0_c_float + 0.15_c_float * sin(t * 6.0_c_float + real(i, c_float)))
            alpha = (0.10_c_float + 0.16_c_float * hero_speed_n) * exp(-age * lerpf(3.0_c_float, 1.9_c_float, hero_speed_n))

            call push_sprite(sprites, count, x + jitter_x, y + jitter_y, depth + 0.12_c_float, hero_angle, &
                0.014_c_float + age * 0.010_c_float, 0.060_c_float + age * (0.040_c_float + 0.030_c_float * hero_speed_n), &
                0.15_c_float, 2.0_c_float, 0.82_c_float, 0.88_c_float, 0.98_c_float, alpha, 0.35_c_float, &
                lerpf(0.40_c_float, 0.82_c_float, hero_speed_n))
        end do

        if (hero_shear <= 0.02_c_float) return

        do i = 1, 7
            seed_a = hash01(307 * i + 23)
            seed_b = hash01(337 * i + 47)
            age = modulo(t * (2.0_c_float + hero_shear * 6.0_c_float) + seed_a * 1.7_c_float, 0.34_c_float)
            lateral = (seed_b - 0.5_c_float) * (0.55_c_float + hero_shear * 1.50_c_float)
            x = hero_x + tail_dx * hero_size * (0.18_c_float + age * 3.2_c_float) + side_dx * hero_size * lateral
            y = hero_y + tail_dy * hero_size * (0.16_c_float + age * 4.0_c_float) + &
                side_dy * hero_size * lateral + age * age * 0.18_c_float
            alpha = hero_shear * exp(-age * 4.9_c_float) * (0.075_c_float + 0.095_c_float * seed_a)

            call push_sprite(sprites, count, x, y, 0.14_c_float + seed_b * 0.08_c_float, hero_angle, &
                hero_size * (0.06_c_float + seed_a * 0.04_c_float), hero_size * (0.11_c_float + seed_b * 0.07_c_float), &
                0.12_c_float, 1.0_c_float, 0.90_c_float, 0.94_c_float, 1.00_c_float, alpha, 0.30_c_float, &
                lerpf(0.20_c_float, 0.62_c_float, hero_speed_n))
        end do
    end subroutine add_hero_trail

    subroutine add_split_events(t, hero_x, hero_y, hero_size, hero_angle, hero_speed_n, sprites, count)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: hero_x
        real(c_float), intent(in) :: hero_y
        real(c_float), intent(in) :: hero_size
        real(c_float), intent(in) :: hero_angle
        real(c_float), intent(in) :: hero_speed_n
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        integer :: j
        real(c_float) :: age
        real(c_float) :: event_t
        real(c_float) :: seed
        real(c_float) :: side_sign
        real(c_float) :: side_dx
        real(c_float) :: side_dy
        real(c_float) :: tail_dx
        real(c_float) :: tail_dy
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: size
        real(c_float) :: alpha
        real(c_float) :: drift

        if (t <= formation_end_t .or. t >= impact_t - 0.30_c_float) return

        tail_dx = sin(hero_angle)
        tail_dy = -cos(hero_angle)
        side_dx = cos(hero_angle)
        side_dy = sin(hero_angle)

        do i = 1, split_event_count
            event_t = split_times(i)
            age = t - event_t
            if (age < 0.0_c_float .or. age > split_life_t) cycle

            do j = 1, 3
                seed = hash01(1009 * i + 73 * j)
                side_sign = split_sides(i) * merge(1.0_c_float, -1.0_c_float, mod(j, 2) == 1)
                drift = hero_size * (0.22_c_float + 0.20_c_float * seed)
                x = hero_x + tail_dx * hero_size * (0.78_c_float + age * (2.8_c_float + seed * 1.4_c_float)) + &
                    side_dx * side_sign * (drift + age * hero_size * (1.4_c_float + seed))
                y = hero_y + tail_dy * hero_size * (0.70_c_float + age * (2.1_c_float + seed)) + &
                    side_dy * side_sign * (drift + age * hero_size * (0.8_c_float + seed * 0.6_c_float)) - &
                    age * age * 0.22_c_float
                size = hero_size * (0.045_c_float + 0.030_c_float * seed) * &
                    (1.0_c_float - 0.24_c_float * smoothstepf(0.0_c_float, split_life_t, age))
                alpha = smoothstepf(0.0_c_float, 0.08_c_float, age) * &
                    (1.0_c_float - smoothstepf(split_life_t * 0.66_c_float, split_life_t, age)) * &
                    (0.16_c_float + 0.12_c_float * seed) * lerpf(0.80_c_float, 1.18_c_float, hero_speed_n)

                call push_sprite(sprites, count, x, y, 0.10_c_float + seed * 0.10_c_float, &
                    hero_angle + side_sign * (0.18_c_float + seed * 0.16_c_float), &
                    size, size * (1.12_c_float + seed * 0.52_c_float), 0.18_c_float, 0.0_c_float, &
                    0.88_c_float, 0.94_c_float, 1.00_c_float, alpha, 0.38_c_float, 0.0_c_float)
            end do
        end do
    end subroutine add_split_events

    subroutine add_splash(t, sprites, count)
        real(c_float), intent(in) :: t
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        integer :: i
        real(c_float) :: age
        real(c_float) :: delay
        real(c_float) :: seed_a
        real(c_float) :: seed_b
        real(c_float) :: vx
        real(c_float) :: vy
        real(c_float) :: x
        real(c_float) :: y
        real(c_float) :: alpha

        if (t <= impact_t) return

        do i = 1, 28
            seed_a = hash01(211 * i + 17)
            seed_b = hash01(251 * i + 41)
            delay = seed_a * 0.10_c_float
            age = (t - impact_t) - delay
            if (age < 0.0_c_float) cycle

            vx = lerpf(-1.8_c_float, 1.8_c_float, seed_a)
            vy = lerpf(1.2_c_float, 3.4_c_float, seed_b)
            x = impact_x + vx * age
            y = puddle_y + 0.02_c_float + vy * age - 4.8_c_float * age * age
            if (y < puddle_y - 0.06_c_float) cycle

            alpha = exp(-age * 2.9_c_float) * 0.88_c_float
            call push_sprite(sprites, count, x, y, -0.18_c_float + seed_b * 0.2_c_float, 0.0_c_float, &
                0.020_c_float + seed_b * 0.016_c_float, 0.030_c_float + seed_b * 0.018_c_float, 0.22_c_float, 3.0_c_float, &
                0.88_c_float, 0.91_c_float, 0.98_c_float, alpha, 0.65_c_float, 0.0_c_float)
        end do
    end subroutine add_splash

    subroutine hero_sample(t, x, y, depth, size)
        real(c_float), intent(in) :: t
        real(c_float), intent(out) :: x
        real(c_float), intent(out) :: y
        real(c_float), intent(out) :: depth
        real(c_float), intent(out) :: size
        real(c_float) :: p
        real(c_float) :: formation
        real(c_float) :: wind_offset
        real(c_float) :: wind_mix
        real(c_float) :: merge_gain
        real(c_float) :: lateral_sway

        merge_gain = merge_growth_at(t)
        if (t <= formation_end_t) then
            formation = smoothstepf(0.0_c_float, formation_end_t, t)
            wind_offset = formation * wind_offset_at(t) * 0.18_c_float
            lateral_sway = 0.10_c_float * sin(0.80_c_float * t + 0.20_c_float) + &
                0.025_c_float * sin(1.45_c_float * t + 0.80_c_float)
            x = -0.48_c_float + lateral_sway + wind_offset
            y = 7.45_c_float + 0.10_c_float * sin(2.3_c_float * t) - 0.18_c_float * formation
            depth = 0.12_c_float * sin(0.7_c_float * t)
            size = lerpf(0.016_c_float, 0.078_c_float, formation) + merge_gain
        else if (t < impact_t) then
            p = smoothstepf(formation_end_t, impact_t, t)
            wind_mix = 1.0_c_float - smoothstepf(impact_t - 1.00_c_float, impact_t - 0.10_c_float, t)
            wind_offset = wind_offset_at(t) * wind_mix * 0.62_c_float
            lateral_sway = wind_mix * ( &
                0.18_c_float * sin(0.70_c_float * (t - formation_end_t) + 0.35_c_float) + &
                0.035_c_float * sin(1.18_c_float * t + 1.20_c_float) &
            )
            x = lerpf(-0.35_c_float, impact_x, p) + wind_offset + lateral_sway
            y = lerpf(7.22_c_float, 0.08_c_float, p) + (1.0_c_float - p * 0.75_c_float) * 0.16_c_float * sin(1.7_c_float * t)
            depth = 0.22_c_float * sin(0.55_c_float * t + 0.3_c_float) + 0.05_c_float * wind_offset
            size = 0.078_c_float + merge_gain + 0.006_c_float * abs(wind_offset)
        else
            x = impact_x
            y = puddle_y + 0.03_c_float
            depth = 0.0_c_float
            size = 0.0_c_float
        end if
    end subroutine hero_sample

    pure real(c_float) function merge_growth_at(t)
        real(c_float), intent(in) :: t
        integer :: i

        merge_growth_at = 0.0_c_float
        do i = 1, merge_event_count
            merge_growth_at = merge_growth_at + &
                merge_gains(i) * smoothstepf(merge_times(i), merge_times(i) + 0.24_c_float, t)
        end do
    end function merge_growth_at

    pure real(c_float) function merge_pulse_at(t)
        real(c_float), intent(in) :: t
        integer :: i
        real(c_float) :: age
        real(c_float) :: pulse
        real(c_float) :: strength

        merge_pulse_at = 0.0_c_float
        do i = 1, merge_event_count
            age = t - merge_times(i)
            if (age < 0.0_c_float .or. age > merge_pulse_life_t) cycle

            strength = saturatef(merge_gains(i) * 82.0_c_float)
            pulse = smoothstepf(0.0_c_float, 0.05_c_float, age) * exp(-age * 5.8_c_float) * &
                (1.0_c_float - smoothstepf(merge_pulse_life_t * 0.66_c_float, merge_pulse_life_t, age))
            merge_pulse_at = merge_pulse_at + strength * pulse
        end do
        merge_pulse_at = saturatef(merge_pulse_at)
    end function merge_pulse_at

    pure real(c_float) function split_activity_at(t)
        real(c_float), intent(in) :: t
        integer :: i
        real(c_float) :: age

        split_activity_at = 0.0_c_float
        do i = 1, split_event_count
            age = t - split_times(i)
            if (age < 0.0_c_float .or. age > split_life_t) cycle

            split_activity_at = split_activity_at + exp(-age * 3.7_c_float) * &
                (1.0_c_float - smoothstepf(split_life_t * 0.55_c_float, split_life_t, age))
        end do
        split_activity_at = saturatef(split_activity_at)
    end function split_activity_at

    pure real(c_float) function wind_offset_at(t)
        real(c_float), intent(in) :: t
        wind_offset_at = &
            gust_wave(t, 2.4_c_float, 3.8_c_float, -0.26_c_float) + &
            gust_wave(t, 4.1_c_float, 5.4_c_float, 0.34_c_float) + &
            gust_wave(t, 6.0_c_float, 7.3_c_float, -0.31_c_float) + &
            gust_wave(t, 8.0_c_float, 9.5_c_float, 0.27_c_float)
    end function wind_offset_at

    pure real(c_float) function gust_wave(t, start_t, end_t, amplitude)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: start_t
        real(c_float), intent(in) :: end_t
        real(c_float), intent(in) :: amplitude
        real(c_float) :: env
        real(c_float) :: phase

        if (t <= start_t .or. t >= end_t) then
            gust_wave = 0.0_c_float
            return
        end if

        env = smoothstepf(start_t, 0.5_c_float * (start_t + end_t), t) * &
            (1.0_c_float - smoothstepf(0.5_c_float * (start_t + end_t), end_t, t))
        phase = (t - start_t) / max(end_t - start_t, 0.001_c_float)
        gust_wave = amplitude * env * (0.65_c_float + 0.35_c_float * sin((1.0_c_float + 2.0_c_float * phase) * pi_f))
    end function gust_wave

    pure real(c_float) function lightning_at(t)
        real(c_float), intent(in) :: t
        lightning_at = flash_cluster(t, 0.8_c_float, 0.30_c_float) + &
            flash_cluster(t, 4.85_c_float, 0.45_c_float) + &
            flash_cluster(t, 8.7_c_float, 0.38_c_float)
        lightning_at = min(lightning_at, 1.0_c_float)
    end function lightning_at

    pure real(c_float) function flash_cluster(t, center_t, strength)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: center_t
        real(c_float), intent(in) :: strength

        flash_cluster = flash_pulse(t, center_t, strength) + &
            flash_pulse(t, center_t + 0.11_c_float, strength * 0.46_c_float) + &
            flash_afterglow(t, center_t + 0.03_c_float, strength * 0.26_c_float)
    end function flash_cluster

    pure real(c_float) function flash_pulse(t, center_t, strength)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: center_t
        real(c_float), intent(in) :: strength
        real(c_float) :: dt
        dt = abs(t - center_t)
        flash_pulse = strength * exp(-dt * 11.0_c_float)
    end function flash_pulse

    pure real(c_float) function flash_afterglow(t, center_t, strength)
        real(c_float), intent(in) :: t
        real(c_float), intent(in) :: center_t
        real(c_float), intent(in) :: strength
        real(c_float) :: dt

        dt = t - center_t
        if (dt <= 0.0_c_float) then
            flash_afterglow = 0.0_c_float
            return
        end if

        flash_afterglow = strength * exp(-dt * 3.2_c_float)
    end function flash_afterglow

    pure real(c_float) function hash01(i)
        integer, intent(in) :: i
        hash01 = fractf(sin(real(i, c_float) * 12.9898_c_float) * 43758.546875_c_float)
    end function hash01

    subroutine push_sprite(sprites, count, x, y, depth, angle, sx, sy, softness, kind, r, g, b, a, emissive, tail)
        type(sprite_instance), intent(inout) :: sprites(max_sprites)
        integer(c_int), intent(inout) :: count
        real(c_float), intent(in) :: x
        real(c_float), intent(in) :: y
        real(c_float), intent(in) :: depth
        real(c_float), intent(in) :: angle
        real(c_float), intent(in) :: sx
        real(c_float), intent(in) :: sy
        real(c_float), intent(in) :: softness
        real(c_float), intent(in) :: kind
        real(c_float), intent(in) :: r
        real(c_float), intent(in) :: g
        real(c_float), intent(in) :: b
        real(c_float), intent(in) :: a
        real(c_float), intent(in) :: emissive
        real(c_float), intent(in) :: tail
        integer :: idx

        if (count >= max_sprites) return

        idx = int(count) + 1
        sprites(idx)%x = x
        sprites(idx)%y = y
        sprites(idx)%depth = depth
        sprites(idx)%angle = angle
        sprites(idx)%sx = sx
        sprites(idx)%sy = sy
        sprites(idx)%softness = softness
        sprites(idx)%kind = kind
        sprites(idx)%r = r
        sprites(idx)%g = g
        sprites(idx)%b = b
        sprites(idx)%a = a
        sprites(idx)%emissive = emissive
        sprites(idx)%tail = tail
        sprites(idx)%aux0 = 0.0_c_float
        sprites(idx)%aux1 = 0.0_c_float
        count = count + 1
    end subroutine push_sprite

end module raindrop_story
