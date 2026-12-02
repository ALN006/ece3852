module sparse_object_color_mapper 
    import geometry_pkg::*;
    #(  parameter   int                     COLOR_WIDTH                     = 4, 
        parameter   int                     LOG_EYE_DISTANCE                = 10,
        parameter   int                     LOG_MAX_BRIGHTNESS_SQRT         = UNIT_SHIFT, 
        parameter   cart_coord_t            LIGHT_ORIGIN                    = '{ default: '1 },
        parameter   cart_coord_2d_t         MAX_DRAW                        = '{ x: dist_t'(1024), y: dist_t'(1024) }          )(
        input       logic                   pix_clk,
        input       logic                   frame_tick,
        input       sphere_t                ball,
        input       cart_coord_2d_t         draw,
        input       logic                   reset,
        output      logic                   is_object,
        output      logic [COLOR_WIDTH-1:0] red, green, blue
    );
    logic drawing_ball_surface;
    dot_t ball_brightness;
    ball_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .MAX_DRAW(MAX_DRAW),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),                            ) occlusion_agnostic_ball_brightness (
        .pix_clk,
        .draw,
        .ball,

        .valid(drawing_ball_surface),
        .brightness(ball_brightness)
    );
    logic drawing_paddle_surface;
    dot_t paddle_brightness;
    paddle_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .MAX_DRAWX(MAX_DRAWX), .MAX_DRAWY(MAX_DRAWY),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),                            ) occlusion_agnostic_paddle_brightness (
        .pix_clk,
        .draw,
        .paddle_top_right,

        .valid(drawing_paddle_surface),
        .brightness(paddle_brightness)
    );
    assign is_object = drawing_ball_surface | drawing_paddle_surface;

    // TODO: put in some occlusion resolution and (brightness, object) -> color here
endmodule