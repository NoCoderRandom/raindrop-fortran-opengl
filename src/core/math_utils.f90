module math_utils
    use iso_c_binding, only: c_float
    implicit none
    private

    real(c_float), parameter, public :: pi_f = 3.14159265358979323846_c_float
    real(c_float), parameter, public :: tau_f = 6.28318530717958647692_c_float

    public :: clampf
    public :: fractf
    public :: lerpf
    public :: saturatef
    public :: smoothstepf

contains

    pure real(c_float) function clampf(x, lo, hi)
        real(c_float), intent(in) :: x
        real(c_float), intent(in) :: lo
        real(c_float), intent(in) :: hi
        clampf = min(max(x, lo), hi)
    end function clampf

    pure real(c_float) function saturatef(x)
        real(c_float), intent(in) :: x
        saturatef = clampf(x, 0.0_c_float, 1.0_c_float)
    end function saturatef

    pure real(c_float) function lerpf(a, b, t)
        real(c_float), intent(in) :: a
        real(c_float), intent(in) :: b
        real(c_float), intent(in) :: t
        lerpf = a + (b - a) * t
    end function lerpf

    pure real(c_float) function smoothstepf(edge0, edge1, x)
        real(c_float), intent(in) :: edge0
        real(c_float), intent(in) :: edge1
        real(c_float), intent(in) :: x
        real(c_float) :: t

        if (abs(edge1 - edge0) < 1.0e-6_c_float) then
            smoothstepf = 0.0_c_float
            return
        end if

        t = saturatef((x - edge0) / (edge1 - edge0))
        smoothstepf = t * t * (3.0_c_float - 2.0_c_float * t)
    end function smoothstepf

    pure real(c_float) function fractf(x)
        real(c_float), intent(in) :: x
        fractf = x - floor(x)
    end function fractf

end module math_utils
