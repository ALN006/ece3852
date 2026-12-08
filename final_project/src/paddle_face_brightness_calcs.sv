module paddle_face_brightness_calcs
    import geometry_pkg::*;
    #(  parameter   int             LOG_MAX_BRIGHTNESS_SQRT                 = UNIT_SHIFT, 
        parameter   cart_coord_t    LIGHT_ORIGIN                            = '{ default: '1 },
        parameter   int             PADDLE_COUNT                            = 2, 
        parameter   angle_t         UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND    = angle_t'(0),
        parameter   angle_t         UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND    = PI,
        parameter   int             SEARCH_LATENCY                          = 9                    )(
        input       logic           clk,
        input       logic           req,
        input       cart_coord_t    paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        input       cart_coord_t    paddle_normals          [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        
        output      dot_t           brightnesses            [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ]
    );

    polar_coord_t   polar_light_vectors [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ];
    cart_coord_t    light_vectors       [ 0 : PADDLE_COUNT - 1 ][ 0: 6 - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT - 1; i++) begin
            for (int j = 0; j < 6 - 1; j++) begin
                polar_light_vectors[i][j] = '{
                    radius: 1 << LOG_MAX_BRIGHTNESS_SQRT,
                    theta:  light_theta[i][j],
                    phi:    light_phi[i][j]
                };
                light_vectors[i][j] = polar_to_cart(polar_light_vectors[i][j]);
                brightnesses[i][j] = -dot(paddle_normals[i][j], light_vectors[i][j]);
            end
        end

    logic [ SEARCH_LATENCY + 1 : 0 ] search_timing_reg; // TODO: check timing here
    always_ff @(posedge clk) if ( req == 1'b1 ) begin 
            search_timing_reg <= { 1'b1, (SEARCH_LATENCY+ 1)'(0) };
        end else begin
            search_timing_reg <= { 1'b0, search_timing_reg[ SEARCH_LATENCY + 1 : 1 ] };
        end

    angle_t light_theta[0:PADDLE_COUNT][0:6-1];
    angle_t light_phi[0:PADDLE_COUNT][0:6-1];
    generate
        for (genvar i = 0; i < PADDLE_COUNT - 1; i++) begin : surface_brightness_calcs
            for (genvar j = 0; j < 6 - 1; j++) begin : search_for_light
                dir_search_3d #(
                    .THETA_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
                    .THETA_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND),
                    .PHI_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
                    .PHI_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND)          ) find_paddle_lighting (
                    .clk,
                    .origin(LIGHT_ORIGIN),
                    .destination(paddle_surface_center[i][j]), // front, left, up, right, down, back
                    .search_tick(search_timing_reg[SEARCH_LATENCY + 1] | search_timing_reg[0]),

                    .theta(light_theta[i][j]),
                    .phi(light_phi[i][j])
                );
            end
        end
    endgenerate
endmodule
