module our_logic 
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
        parameter   logic [ COLOR_WIDTH - 1 : 0 ]   BALL_BLUE               = '1, 
        parameter   dist_t                          RADIUS_BUTTON_INCR      = 2,
        parameter   angle_t                         ANGLE_BUTTON_INCR       = 2,
        parameter   sphere_t                        BALL_AT_RESTART         = '{ default: '1},    
        parameter   polar_coord_t                   PADDLE_AT_RESTART       = '{ default: '1}, 
        parameter   cart_coord_t                    BALL_RESTART_VELOCITY   = '{ default: '1}                               )( 
        input       logic                           pix_clk,    // TODO: confirm that using just one clock is ok, perhaps its even better for things to meet timing
        input       logic                           reset,
        input       cart_coord_2d_t                 draw,
        input       logic [ 6           - 1 : 0 ]   buttons             [ 0 : PADDLE_COUNT  - 1 ],
        output      logic [ COLOR_WIDTH - 1 : 0 ]   red, green, blue,
        output      logic [ 15 : 0 ]                scores              [ 0 : 1 ],
        output      logic                           paddle_surface_hit, ball_surface_hit
    );
    logic frame_tick;
    assign frame_tick = (draw.x == dist_t'(640)) && (draw.y == dist_t'(480));
    occlusion_handling_color_mapper #(
        .COLOR_WIDTH(COLOR_WIDTH),
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .MAX_DRAW(MAX_DRAW),
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_RED(PADDLE_RED), .PADDLE_GREEN(PADDLE_GREEN), .PADDLE_BLUE(PADDLE_BLUE),
        .BALL_RED(BALL_RED), .BALL_GREEN(BALL_GREEN), .BALL_BLUE(BALL_BLUE)                                 ) draw_logic (
        .pix_clk,
        .ball,
        .vertices(paddle_vertices),
        .paddle_surface_center,
        .paddle_normals,
        .draw,
        .frame_tick,
        // .reset,

        .red, .green, .blue,
        .paddle_surface_hit, .ball_surface_hit
    ); 
    polar_coord_t   paddle_normals              [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ]; // radially front, left, up, right, down, back
    polar_coord_t   paddle_surface_center       [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ]; // radially front, left, up, right, down, back
    cart_coord_t    paddle_center               [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_theta_dir    [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_phi_dir      [ 0 : PADDLE_COUNT - 1 ];
    polar_coord_t   paddle_vertices             [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    cart_coord_t    paddle_top_right_cart       [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_inward_normals       [ 0 : PADDLE_COUNT - 1 ];
    paddle_attributes #( // TODO: make this a submodule of the module paddle_attributes (to be created)
        .PADDLE_COUNT(PADDLE_COUNT)                                                                         ) normal_vector_gen (
        .paddle_top_right,
        
        .paddle_top_right_cart,
        .normals(paddle_normals),
        .paddle_center,
        .span_in_theta_dir(paddle_span_in_theta_dir),
        .span_in_phi_dir(paddle_span_in_phi_dir),
        .vertices(paddle_vertices),
        .paddle_surface_center
    );
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
            paddle_inward_normals[i] = polar_to_cart(paddle_normals[i][0]);
        end
    sphere_t ball;
    ball_motion #(
        .PADDLE_COUNT(PADDLE_COUNT),
        .BALL_AT_RESTART(BALL_AT_RESTART),
        .BALL_RESTART_VELOCITY(BALL_RESTART_VELOCITY)                                                       ) ball_position_setter (
        .clk(pix_clk),
        .reset,
        .frame_tick,
        .paddle_top_right_cart,
        .paddle_inward_normals,
        .paddle_center,
        .paddle_span_in_theta_dir,
        .paddle_span_in_phi_dir,

        .ball, .scores
    );
    polar_coord_t           paddle_top_right    [ 0 : PADDLE_COUNT  - 1 ];
    paddle_motion #(
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_AT_RESTART(PADDLE_AT_RESTART),
        .RADIUS_BUTTON_INCR(RADIUS_BUTTON_INCR),
        .ANGLE_BUTTON_INCR(ANGLE_BUTTON_INCR)                                                               ) paddle_position_setter (
        .reset,
        .frame_tick,
        .clk(pix_clk),
        .buttons,

        .paddle_top_right
    );
endmodule
