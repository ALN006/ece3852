module our_logic 
    import geometry_pkg::*;
    #(  parameter   int                                         KEYCODES_PER_PADDLE                                                     = 3,
        parameter   int                                         KEYCODE_WIDTH                                                           = 8,
        parameter   logic signed [ KEYCODE_WIDTH   - 1 : 0 ]    INPUT_KEYS              [ 0 : PADDLE_COUNT*KEYCODES_PER_PADDLE    - 1 ] = '{ default: '1},
        parameter   int                                         COLOR_WIDTH                                                             = 10,
        parameter   int                                         PADDLE_COUNT                                                            = 2,
        parameter   polar_coord_t                               PADDLE_AT_RESTART                                                       = '{ default: '1},
        parameter   sphere_t                                    BALL_AT_RESTART                                                         = '{ default: '1},     
        parameter   cart_coord_t                                BALL_RESTART_VELOCITY                                                   = '{ default: '1},
        parameter   cart_coord_t                                LIGHT_ORIGIN                                                            = '{ default: '1},
        parameter   int                                         LOG_EYE_DISTANCE                                                        = 10  )( // distance in pixels from screen
        input       logic                                       clk,
        input       logic                                       pix_clk,
        input       logic                                       reset,
        input       dist_t                                      drawX, drawY,
        input       logic [ KEYCODE_WIDTH   - 1 : 0 ]           keycodes                [ 0 : PADDLE_COUNT*KEYCODES_PER_PADDLE    - 1],
        output      logic [ COLOR_WIDTH     - 1 : 0 ]           red, green, blue
    );
    occlusion_handling_color_mapper #(
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .COLOR_WIDTH(COLOR_WIDTH),
        .PADDLE_COUNT(PADDLE_COUNT)  
    ) draw_logic (   // TODO: implement this to handle occlusion
        .clk,           // TODO: consider passing in faster clock
        .pix_clk,
        .ball,
        .paddles,
        .paddles_surface_normals,
        .drawX, .drawY,
        .frame_tick,
        .reset,

        .red, .green, .blue 
    ); 
    cart_coord_t    paddles_inward_normal_vector    [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddles_side_normal_vector      [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ];
    cart_coord_t    paddle_center                   [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_theta_dir        [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_span_in_phi_dir          [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_vertices                 [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    cart_coord_t    paddle_top_right_in_cart        [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_surface_center           [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ];
    paddle_vectors #( // TODO: make this a submodule of the module paddle_attributes (to be created)
        .PADDLE_COUNT(PADDLE_COUNT)
    ) normal_vector_gen (
        .paddle_top_right,
        
        .inward_normals(paddles_inward_normal_vector),
        .side_normals(paddles_side_normal_vector).
        .paddle_center,
        .span_in_theta_dir(paddle_span_in_theta_dir),
        .span_in_phi_dir(paddle_span_in_phi_dir),
        .paddle_vertices,
        .paddle_surface_center
    );
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
            paddle_top_right_in_cart[i] = paddle_vertices[i][0];
        end

    logic           frame_tick; // TODO: drive based on drawX drawY
    sphere_t        ball;
    polar_coord_t   paddles                         [ 0 : PADDLE_COUNT - 1 ];
    physics_engine # (
        .KEYCODES_PER_PADDLE(KEYCODES_PER_PADDLE),
        .KEYCODE_WIDTH(KEYCODE_WIDTH),
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_AT_RESTART(PADDLE_AT_RESTART),
        .BALL_AT_RESTART(BALL_AT_RESTART),
        .INPUT_KEYS(INPUT_KEYS)  
    ) frame_gen_logic ( 
        .clk,
        .frame_tick,
        .reset,
        .keycodes,
        .paddles_inward_normal_vector,
        .paddle_center,
        .paddle_top_right_in_cart,
        .paddle_span_in_theta_dir,
        .paddle_span_in_phi_dir,
        
        .ball,
        .paddle_top_right
    );
endmodule
