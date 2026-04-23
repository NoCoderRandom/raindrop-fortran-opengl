module film_types
    use iso_c_binding, only: c_float, c_int
    implicit none
    private

    integer(c_int), parameter, public :: max_sprites = 384

    ! Shared ABI structs passed from the Fortran story layer to the C/OpenGL renderer.
    type, bind(C), public :: sprite_instance
        real(c_float) :: x = 0.0_c_float
        real(c_float) :: y = 0.0_c_float
        real(c_float) :: depth = 0.0_c_float
        real(c_float) :: angle = 0.0_c_float
        real(c_float) :: sx = 0.0_c_float
        real(c_float) :: sy = 0.0_c_float
        real(c_float) :: softness = 0.0_c_float
        real(c_float) :: kind = 0.0_c_float
        real(c_float) :: r = 0.0_c_float
        real(c_float) :: g = 0.0_c_float
        real(c_float) :: b = 0.0_c_float
        real(c_float) :: a = 0.0_c_float
        real(c_float) :: emissive = 0.0_c_float
        real(c_float) :: tail = 0.0_c_float
        real(c_float) :: aux0 = 0.0_c_float
        real(c_float) :: aux1 = 0.0_c_float
    end type sprite_instance

    type, bind(C), public :: frame_params
        real(c_float) :: time = 0.0_c_float
        real(c_float) :: camera_x = 0.0_c_float
        real(c_float) :: camera_y = 0.0_c_float
        real(c_float) :: zoom = 0.0_c_float
        real(c_float) :: lightning = 0.0_c_float
        real(c_float) :: storm_mix = 0.0_c_float
        real(c_float) :: fade_alpha = 0.0_c_float
        real(c_float) :: puddle_level = 0.0_c_float
        real(c_float) :: ripple_x = 0.0_c_float
        real(c_float) :: ripple_y = 0.0_c_float
        real(c_float) :: ripple_radius = 0.0_c_float
        real(c_float) :: ripple_alpha = 0.0_c_float
        real(c_float) :: ripple_thickness = 0.0_c_float
        real(c_float) :: title_alpha = 0.0_c_float
        real(c_float) :: fog_density = 0.0_c_float
        real(c_float) :: hero_x = 0.0_c_float
        real(c_float) :: hero_y = 0.0_c_float
        real(c_float) :: hero_depth = 0.0_c_float
        real(c_float) :: hero_angle = 0.0_c_float
        real(c_float) :: hero_scale = 0.0_c_float
        real(c_float) :: hero_alpha = 0.0_c_float
        real(c_float) :: hero_highlight = 0.0_c_float
        real(c_float) :: hero_tail = 0.0_c_float
        real(c_float) :: hero_shear = 0.0_c_float
    end type frame_params

end module film_types
