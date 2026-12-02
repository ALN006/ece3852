module our_logic 
    import geometry_pkg::*;
    #(  parameter   int                                 COLOR_WIDTH                                                             = 4,
        parameter   int                                 PADDLE_COUNT                                                            = 2,
        parameter   polar_coord_t                       PADDLE_AT_RESTART                                                       = '{ default: '1},
        parameter   dist_t                              RADIUS_BUTTON_INCR                                                      = 2,
        parameter   angle_t                             ANGLE_BUTTON_INCR                                                       = 2,
        parameter   sphere_t                            BALL_AT_RESTART                                                         = '{ default: '1},     
        parameter   cart_coord_t                        BALL_RESTART_VELOCITY                                                   = '{ default: '1},
        parameter   cart_coord_t                        LIGHT_ORIGIN                                                            = '{ default: '1},
        parameter   int                                 LOG_EYE_DISTANCE                                                        = 10  )( // distance in pixels from screen
        input       logic                               clk,
        input       logic                               pix_clk,
        input       logic                               reset,
        input       cart_coord_2d_t                     draw,
        input       logic [ 6  - 1 : 0 ]                buttons                     [ 0 : PADDLE_COUNT  - 1 ],
        output      logic [ COLOR_WIDTH     - 1 : 0 ]   red, green, blue
    );
    occlusion_handling_color_mapper #(
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .COLOR_WIDTH(COLOR_WIDTH),
        .PADDLE_COUNT(PADDLE_COUNT)                                                                         ) draw_logic (   // TODO: implement this to handle occlusion
        .clk,           // TODO: consider passing in faster clock
        .pix_clk,
        .ball,
        .paddles_surface_normals,
        .draw,
        .frame_tick,
        .reset,

        .red, .green, .blue 
    ); 
    cart_coord_t    paddle_inward_normal_vector [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_side_normal_vector   [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ];
    cart_coord_t    paddle_center               [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_theta_dir    [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_phi_dir      [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_vertices             [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    cart_coord_t    paddle_top_right_in_cart    [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_surface_center       [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ];
    paddle_attributes #( // TODO: make this a submodule of the module paddle_attributes (to be created)
        .PADDLE_COUNT(PADDLE_COUNT)                                                                         ) normal_vector_gen (
        .paddle_top_right,
        
        .inward_normals(paddle_inward_normal_vector),
        .side_normals(paddle_side_normal_vector),
        .paddle_center,
        .span_in_theta_dir(paddle_span_in_theta_dir),
        .span_in_phi_dir(paddle_span_in_phi_dir),
        .vertices(paddle_vertices),
        .paddle_surface_center
    );
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
            paddle_top_right_in_cart[i] = paddle_vertices[i][0];
        end
    sphere_t ball;
    ball_motion #(
        .PADDLE_COUNT(PADDLE_COUNT),
        .BALL_AT_RESTART(BALL_AT_RESTART),
        .BALL_RESTART_VELOCITY(BALL_RESTART_VELOCITY),                                                      ) ball_position_setter (
        .clk, .reset,
        .frame_tick,
        .paddle_top_right_in_cart,
        .paddle_inward_normal_vector,
        .paddle_center,
        .paddle_span_in_theta_dir,
        .paddle_span_in_phi_dir,

        .ball
    );
    polar_coord_t           paddle_top_right    [ 0 : PADDLE_COUNT  - 1 ];
    paddle_motion #(
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_AT_RESTART(PADDLE_AT_RESTART),
        .RADIUS_BUTTON_INCR(RADIUS_BUTTON_INCR),
        .ANGLE_BUTTON_INCR(ANGLE_BUTTON_INCR)                                                               ) paddle_position_setter (
        .clk, .reset,
        .frame_tick,
        .buttons,

        .paddle_top_right
    );
endmodule
