/* verilator lint_off UNUSEDSIGNAL */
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
        input       logic                   frame_tick,
        input       sphere_t                ball,
        input       cart_coord_2d_t         draw,
        input       polar_coord_t           paddle_vertices              [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       polar_coord_t           paddle_surface_center       [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        input       polar_coord_t           paddle_normals              [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        output      logic                   is_object,
        output      logic [COLOR_WIDTH-1:0] red, green, blue,
        output      logic                   paddle_surface_hit, ball_surface_hit
    );
    //logic ball_surface_hit;
    dir_t ball_light_dir, ball_normal_dir;
    ball_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .MAX_DRAW(MAX_DRAW),
        .LIGHT_ORIGIN(LIGHT_ORIGIN)                            ) occlusion_agnostic_ball_brightness (
        .pix_clk,
        .draw,
        .ball,

        .valid(ball_surface_hit),
        .light_dir(ball_light_dir),
        .normal_dir(ball_normal_dir)
    );
    //logic paddle_surface_hit;
    dir_t paddle_light_dir, paddle_normal_dir;
    dist_t paddle_center_z;
    paddle_surface_brightness #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .MAX_DRAW(MAX_DRAW),
        .LIGHT_ORIGIN(LIGHT_ORIGIN)                            ) occlusion_agnostic_paddle_brightness (
        .clk(pix_clk),
        .frame_tick,
        .draw,
        .paddle_vertices,
        .eye('{ x: ball.center.x, y: ball.center.y, z: TOP_LEFT.z - dist_t'(1 << LOG_EYE_DISTANCE)}),
        .paddle_surface_center,
        .paddle_normals,

        .valid(paddle_surface_hit),
        .light_dir(paddle_light_dir),
        .normal_dir(paddle_normal_dir),
        .paddle_center_z
    );
    assign is_object = ball_surface_hit | paddle_surface_hit;

    dir_t light_dir, normal_dir;
    dot_t brightness;
    logic drawing_ball;
    logic [COLOR_WIDTH-1:0] saturated_red, saturated_green, saturated_blue;
    always_comb begin
        case({ball_surface_hit, paddle_surface_hit, paddle_center_z > ball.center.z}) 
            3'b000: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {12'h0A0,    16'hAAAA   };
            3'b001: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {12'h0A0,    16'hAAAA   };
            3'b010: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {PADDLE_RED,  PADDLE_GREEN,   PADDLE_BLUE,    paddle_light_dir,   paddle_normal_dir   };
            3'b011: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {PADDLE_RED,  PADDLE_GREEN,   PADDLE_BLUE,    paddle_light_dir,   paddle_normal_dir   };
            3'b100: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {BALL_RED,    BALL_GREEN,     BALL_BLUE,      ball_light_dir,     ball_normal_dir     };
            3'b101: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {BALL_RED,    BALL_GREEN,     BALL_BLUE,      ball_light_dir,     ball_normal_dir     }; 
            3'b110: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {BALL_RED,    BALL_GREEN,     BALL_BLUE,      ball_light_dir,     ball_normal_dir     }; 
            3'b111: {saturated_red, saturated_green, saturated_blue, light_dir, normal_dir} = {PADDLE_RED,  PADDLE_GREEN,   PADDLE_BLUE,    paddle_light_dir,   paddle_normal_dir   };
        endcase
        brightness = -dot_dir( light_dir, normal_dir);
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
/* verilator lint_on UNUSEDSIGNAL */
