module occlusion_handling_color_mapper 
    import geometry_pkg::*;
    #(  parameter   int                             COLOR_WIDTH             = 4,
        parameter   int                             LOG_EYE_DISTANCE        = 10,
        parameter   int                             LOG_MAX_BRIGHTNESS_SQRT = UNIT_SHIFT,
        parameter   cart_coord_t                    LIGHT_ORIGIN            = '{ default: '1},
        parameter   cart_coord_2d_t                 MAX_DRAW                = '{ x: dist_t'(1024), y: dist_t'(1024) },
        parameter   int                             PADDLE_COUNT            = 2,
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   PADDLE_RED              = '1, 
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   PADDLE_GREEN            = '1, 
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   PADDLE_BLUE             = '1, 
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   BALL_RED                = '1, 
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   BALL_GREEN              = '1, 
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   BALL_BLUE               = '1                                          )( 
        input       logic                           pix_clk,    // probably all logic here should run on pix_clk
        input       cart_coord_2d_t                 draw,
        input       cart_coord_t                    vertices,
        input       cart_coord_t                    paddle_surface_center,
        input       cart_coord_t                    paddle_inward_normal_vector [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t                    paddle_side_normal_vector   [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ],
        input       sphere_t                        ball,
        input       logic                           frame_tick,
        input       logic                           reset,
        output      logic [ COLOR_WIDTH - 1 : 0 ]   red, green, blue
    );
    logic is_object;
    logic [ COLOR_WIDTH   - 1 : 0 ] object_red, object_green, object_blue;
    sparse_object_color_mapper #(
        .COLOR_WIDTH(COLOR_WIDTH),
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .MAX_DRAW(MAX_DRAW),
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_RED(PADDLE_RED), .PADDLE_GREEN(PADDLE_GREEN), .PADDLE_BLUE(PADDLE_BLUE),
        .BALL_RED(BALL_RED), .BALL_GREEN(BALL_GREEN), .BALL_BLUE(BALL_BLUE),
        .RADIUS_BUTTON_INCR(RADIUS_BUTTON_INCR), .ANGLE_BUTTON_INCR(ANGLE_BUTTON_INCR),
          
    ) draw_objects (
        .pix_clk, .reset,
        .draw,
        .vertices,
        .paddle_surface_center,
        .paddle_inward_normal_vector,
        .paddle_side_normal_vector,
        .ball,
        .frame_tick,

        .is_object, // I'm taking this to mean "there is an object displayed in this pixel"
        .red(object_red), .green(object_green), .blue(object_blue)
    );
    always_comb begin : draw_background_if_not_is_object
        { red, green, blue } = (is_object == 1'b1) ? { object_red, object_green, object_blue} : '0;   // TODO: put a real bg drawing solution here
    end
endmodule
