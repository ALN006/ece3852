// TODO: split into different modules, this is not fun to read

// Assumption: eye is RIGHT in front of the ball - keep your eye on the ball
module paddle_surface_brightness
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE                                                = 10,
        parameter   int             LOG_MAX_BRIGHTNESS_SQRT                                         = UNIT_SHIFT,
        parameter   dist_t          MAX_DRAWX                                                       = dist_t'(1024),
        parameter   dist_t          MAX_DRAWY                                                       = dist_t'(1024),
        parameter   cart_coord_t    LIGHT_ORIGIN                                                    = '{ default: '1 },
        parameter   int             PADDLE_COUNT                                                    = 2                 )(
        input       logic           clk,
        input       logic           frame_tick,
        input       cart_coord_2d_t draw,
        input       cart_coord_t    vertices                [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t eye_xy, // assume eye is at (eye_xy.x, eye_xy.y, -2**LOG_EYE_DISTANCE + TOP_LEFT.z)
        input       cart_coord_t    paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // front, left, up, right, down, back
        input       cart_coord_t    inward_normals, // TODO: actually get the whole input chain set up for tese
        input       cart_coord_t    side_normals,
        // input paddle information
        output      logic           valid,
        output      dot_t           brightness,
        output      dist_t          paddle_center_z, // Z coord of center of paddle being drawn
    );

    cart_coord_2d_t screen_vertices[0:PADDLE_COUNT-1][0:8-1];
    logic done [0:PADDLE_COUNT-1][0:(8*2)-1];
    paddle_screen_vertices #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .PADDLE_COUNT(PADDLE_COUNT)
    )(
        .vertices,
        .eye_xy,
        .frame_tick,

        .screen_vertices,
        .done
    );
endmodule