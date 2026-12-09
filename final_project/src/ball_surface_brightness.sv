// TODO: need to do some timing analysis on this module
module ball_surface_brightness
    import geometry_pkg::*;
    #(  parameter   int                     LOG_EYE_DISTANCE                        = 10,
        parameter   int                     LOG_MAX_BRIGHTNESS_SQRT                 = UNIT_SHIFT, 
        parameter   cart_coord_2d_t         MAX_DRAW                                = '{ x: dist_t'(1024), y: dist_t'(1024) },
        parameter   cart_coord_t            LIGHT_ORIGIN                            = '{ default: '1 }                          )( 
        input       logic                   pix_clk,                                // TODO: make sure this slow clock is ok    
        input       logic                   reset,
        input       sphere_t                ball,  
        input       cart_coord_2d_t         draw, 
        input       cart_coord_2d_t         raw_draw,
        output      logic                   valid,
        output      dot_t                   brightness
    );
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND    = angle_t'(0);
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND    = PI;
    localparam  int     SEARCH_LATENCY                          = $clog2(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND - UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND) + 2;
    localparam  int     EXTRA_PIPELINE_STAGES                   = 2; // light/normal vec reg, brightness reg
    localparam  int     LANE_SEL_VAR_WIDTH                      = (SEARCH_LATENCY > 1) ? $clog2(SEARCH_LATENCY) : 1; 
    localparam  int     LOOKAHEAD                               = SEARCH_LATENCY + EXTRA_PIPELINE_STAGES;               
    cart_coord_t    future_surface;
    ball_surface_future #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .LOOKAHEAD(LOOKAHEAD),
        .MAX_DRAW(MAX_DRAW)                    ) surface_corresponding_to_pixel_latency_clock_cycles_ahead (
        .ball,
        .draw,
        .raw_draw,

        .valid,
        .future_surface
    );

    logic [ LANE_SEL_VAR_WIDTH - 1 : 0 ] lane;
    always_ff @( posedge pix_clk ) lane <= (lane < LANE_SEL_VAR_WIDTH'(SEARCH_LATENCY - 1)) ? lane + 1 : '0; // TODO: consider adding a reset for sim

    cart_coord_t light_vec, normal_vec;
    always_ff @( posedge pix_clk ) begin : output_pipeline
        light_vec <= polar_to_cart('{ radius: 1 << LOG_MAX_BRIGHTNESS_SQRT, theta: light_theta[lane], phi: light_phi[lane]});
        normal_vec <= polar_to_cart('{ radius: 1 << LOG_MAX_BRIGHTNESS_SQRT, theta: normal_theta[lane], phi: normal_phi[lane]});

        brightness <= -dot(light_vec, normal_vec);
    end

    cart_coord_t    destination     [ 0 : SEARCH_LATENCY - 1 ];  
    logic           restart         [ 0 : SEARCH_LATENCY - 1 ];
    angle_t         light_theta     [ 0 : SEARCH_LATENCY - 1 ];
    angle_t         light_phi       [ 0 : SEARCH_LATENCY - 1 ];
    angle_t         normal_theta    [ 0 : SEARCH_LATENCY - 1 ];
    angle_t         normal_phi      [ 0 : SEARCH_LATENCY - 1 ];
    generate
        for (genvar i = 0;  i < SEARCH_LATENCY; i++) begin : vector_search_lane
            assign restart[i] = (lane == i);
            always_ff @(posedge pix_clk) if (restart[i] == 1'b1) destination[i] <= future_surface;
            dir_search_3d #(
                .THETA_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
                .THETA_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND),
                .PHI_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
                .PHI_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND)          ) find_light_vector (
                .clk(pix_clk),
                .origin(LIGHT_ORIGIN),
                .destination(destination[i]),
                .search_tick(restart[i]),

                .theta(light_theta[i]),
                .phi(light_phi[i])
            );
            dir_search_3d #(
                .THETA_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
                .THETA_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND),
                .PHI_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND + PI - angle_t'(1)),
                .PHI_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND + PI - angle_t'(1))          ) find_normal_vector (
                .clk(pix_clk),
                .origin(ball.center),
                .destination(destination[i]),
                .search_tick(restart[i]),

                .theta(normal_theta[i]),
                .phi(normal_phi[i])
            );
        end
    endgenerate
endmodule
