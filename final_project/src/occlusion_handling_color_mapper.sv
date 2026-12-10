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
        input       polar_coord_t                   paddle_vertices         [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       polar_coord_t                   paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        input       polar_coord_t                   paddle_normals          [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        input       sphere_t                        ball,
        input       logic                           frame_tick,
        output      logic [ COLOR_WIDTH - 1 : 0 ]   red, green, blue,
        output      logic                           paddle_surface_hit, ball_surface_hit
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
        .BALL_RED(BALL_RED), .BALL_GREEN(BALL_GREEN), .BALL_BLUE(BALL_BLUE)
    ) draw_objects (
        .pix_clk, //.reset,
        .draw,
        .paddle_vertices,
        .paddle_surface_center,
        .paddle_normals,
        .ball,
        .frame_tick,

        .is_object, // I'm taking this to mean "there is an object displayed in this pixel"
        .red(object_red), .green(object_green), .blue(object_blue),
        .paddle_surface_hit, .ball_surface_hit
    );
    always_comb begin : draw_background_if_not_is_object
        { red, green, blue } = (is_object == 1'b1) 
            ? { object_red, object_green, object_blue} 
            : { {4{&{draw.x[4:0]} | &{draw.y[4:0]}}}, 
                4'b0, 
                {4{&{draw.x[2:0]} | &{draw.y[3:0]}}}
            };
    end
endmodule
