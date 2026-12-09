module sparse_object_color_mapper 
    import geometry_pkg::*;
    #(  parameter   int                     COLOR_WIDTH                     = 4, 
        parameter   int                     LOG_EYE_DISTANCE                = 10,
        parameter   int                     LOG_MAX_BRIGHTNESS_SQRT         = UNIT_SHIFT, 
        parameter   cart_coord_t            LIGHT_ORIGIN                    = '{ default: '1 },
        parameter   cart_coord_2d_t         MAX_DRAW                        = '{ x: dist_t'(1024), y: dist_t'(1024) },
        parameter   int                     PADDLE_COUNT                    = 2,
        parameter   logic [COLOR_WIDTH-1:0] PADDLE_RED                      = '1, 
        parameter   logic [COLOR_WIDTH-1:0] PADDLE_GREEN                    = '1, 
        parameter   logic [COLOR_WIDTH-1:0] PADDLE_BLUE                     = '1,
        parameter   logic [COLOR_WIDTH-1:0] BALL_RED                        = '1, 
        parameter   logic [COLOR_WIDTH-1:0] BALL_GREEN                      = '1, 
        parameter   logic [COLOR_WIDTH-1:0] BALL_BLUE                       = '1                )(
        input       logic                   pix_clk,
        input       logic                   reset,
        input       cart_coord_2d_t         draw,
        input       cart_coord_t            vertices                    [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_t            paddle_surface_center       [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        input       logic                   frame_tick,
        input       sphere_t                ball,
        input       cart_coord_t            paddle_center               [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t            paddle_normals              [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        output      logic                   is_object,
        output      logic [COLOR_WIDTH-1:0] red, green, blue
    );
    logic ball_surface_hit;
    dot_t ball_brightness;
    cart_coord_2d_t draw_wrt_world;
    assign draw_wrt_world = '{
        x: draw.x + TOP_LEFT.x,
        y: draw.y + TOP_LEFT.y
    };
    ball_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .MAX_DRAW(MAX_DRAW),
        .LIGHT_ORIGIN(LIGHT_ORIGIN)                            ) occlusion_agnostic_ball_brightness (
        .pix_clk,
        .draw(draw_wrt_world),
        .raw_draw(draw),
        .ball,

        .valid(ball_surface_hit),
        .brightness(ball_brightness)
    );
    logic paddle_surface_hit;
    dot_t paddle_brightness;
    dist_t paddle_center_z;
    paddle_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .MAX_DRAW(MAX_DRAW),
        .LIGHT_ORIGIN(LIGHT_ORIGIN)                            ) occlusion_agnostic_paddle_brightness (
        .clk(pix_clk),
        .frame_tick,
        .draw,
        .vertices,
        .eye_xy('{ x: ball.center.x, y: ball.center.y}),
        .paddle_surface_center,
        .paddle_normals,

        .valid(paddle_surface_hit),
        .brightness(paddle_brightness),
        .paddle_center_z
    );
    assign is_object = ball_surface_hit;// | paddle_surface_hit;

    dot_t brightness;
    logic drawing_ball;
    logic [COLOR_WIDTH-1:0] saturated_red, saturated_green, saturated_blue;
    always_comb begin 
        if ((ball_surface_hit & paddle_surface_hit) == 1'b1) begin 
            if ((paddle_center_z > ball.center.z) == 1'b1) begin 
                brightness = ball_brightness;
                drawing_ball = 1'b1;
            end else begin 
                brightness = paddle_brightness;
                drawing_ball = 1'b0;
            end
        end else begin 
            if (ball_surface_hit == 1'b1) begin
                brightness = ball_brightness; 
                drawing_ball = 1'b1;
            end else begin 
                brightness = paddle_brightness;
                drawing_ball = 1'b0;
            end
        end
        {saturated_red, saturated_green, saturated_blue} = (drawing_ball == 1'b1) ? {BALL_RED, BALL_GREEN, BALL_BLUE} : {PADDLE_RED, PADDLE_GREEN, PADDLE_BLUE};
    end

    shading_calc #(
        .COLOR_WIDTH(COLOR_WIDTH),
        .LOG_MAX_BRIGHTNESS(2*LOG_MAX_BRIGHTNESS_SQRT)
    ) color_gen (
        .brightness,
        .red(saturated_red), .green(saturated_green), .blue(saturated_blue),
        .shaded_red(red), .shaded_green(green), .shaded_blue(blue)
    );
endmodule