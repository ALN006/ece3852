module occlusion_handling_color_mapper 
    import geometry_pkg::*;
    #(  parameter   int                             COLOR_WIDTH         = 4,
        parameter   cart_coord_2d_t                 MAX_DRAW            = '{ x: dist_t'(1024), y: dist_t'(1024) },
        parameter   int                             PADDLE_COUNT        = 2,
        parameter   cart_coord_t                    LIGHT_ORIGIN        = '{ default: '1},
        parameter   int                             LOG_EYE_DISTANCE    = 10   )( // ASSUPTION: the xy possition is the same as that of the ball
        input       logic                           pix_clk,    // probably all logic here should run on pix_clk
        input       cart_coord_2d_t                 draw,
        input       cart_coord_t                    vertices,
        input       sphere_t                        ball,
        input       logic                           frame_tick,
        input       logic                           reset,
        output      logic [ COLOR_WIDTH   - 1 : 0 ] red, green, blue
    );
    logic is_object;
    logic [ COLOR_WIDTH   - 1 : 0 ] object_red, object_green, object_blue;
    sparse_object_color_mapper #(
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .COLOR_WIDTH(COLOR_WIDTH),
        .MAX_DRAW(MAX_DRAW),
        .PADDLE_COUNT(PADDLE_COUNT) 
    ) draw_objects (  // TODO: nick please handle the paddle drawing and occlusion here, I can help with the sphere drawing
        .pix_clk, .reset,
        .draw,
        .vertices,
        .ball,
        .frame_tick,

        .is_object, // I'm taking this to mean "there is an object displayed in this pixel"
        .red(object_red), .green(object_green), .blue(object_blue)
    );
    always_comb begin : draw_background_if_not_is_object
        { red, green, blue } = (is_object == 1'b1) ? { object_red, object_green, object_blue} : '0;   // TODO: put a real bg drawing solution here
    end
endmodule
