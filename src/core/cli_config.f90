module cli_config
    use iso_c_binding, only: c_int
    implicit none
    private

    type, public :: app_config
        integer(c_int) :: width = 1920
        integer(c_int) :: height = 1080
        integer(c_int) :: fps = 60
        logical :: capture = .false.
        logical :: once = .false.
        logical :: vsync = .true.
        character(len=512) :: capture_dir = ""
    end type app_config

    public :: parse_command_line

contains

    subroutine parse_command_line(cfg)
        type(app_config), intent(inout) :: cfg
        integer :: argc
        integer :: i
        character(len=512) :: arg

        argc = command_argument_count()
        i = 1

        do while (i <= argc)
            call get_command_argument(i, arg)
            select case (trim(arg))
            case ("--width")
                i = i + 1
                call require_value(i, argc, "--width")
                call get_command_argument(i, arg)
                read(arg, *) cfg%width
            case ("--height")
                i = i + 1
                call require_value(i, argc, "--height")
                call get_command_argument(i, arg)
                read(arg, *) cfg%height
            case ("--fps")
                i = i + 1
                call require_value(i, argc, "--fps")
                call get_command_argument(i, arg)
                read(arg, *) cfg%fps
            case ("--capture")
                i = i + 1
                call require_value(i, argc, "--capture")
                call get_command_argument(i, cfg%capture_dir)
                cfg%capture = .true.
                cfg%vsync = .false.
            case ("--once")
                cfg%once = .true.
            case ("--no-vsync")
                cfg%vsync = .false.
            case ("--help")
                call print_help_and_stop()
            case default
                write(*, '(a)') "Unknown option: " // trim(arg)
                call print_help_and_stop(1)
            end select
            i = i + 1
        end do

        if (cfg%capture) cfg%once = .true.
        if (cfg%fps < 24) cfg%fps = 24
        if (cfg%width < 640) cfg%width = 640
        if (cfg%height < 360) cfg%height = 360
    end subroutine parse_command_line

    subroutine require_value(i, argc, option_name)
        integer, intent(in) :: i
        integer, intent(in) :: argc
        character(len=*), intent(in) :: option_name

        if (i > argc) then
            write(*, '(a)') "Missing value for " // trim(option_name)
            call print_help_and_stop(1)
        end if
    end subroutine require_value

    subroutine print_help_and_stop(exit_code)
        integer, intent(in), optional :: exit_code
        integer :: code

        code = 0
        if (present(exit_code)) code = exit_code

        write(*, '(a)') "Usage: ./raindrop [--width N] [--height N] [--fps N] [--capture DIR] [--once] [--no-vsync]"
        stop code
    end subroutine print_help_and_stop

end module cli_config
