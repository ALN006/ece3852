/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off WIDTHEXPAND */
module paddle_face_brightness_calcs
    import geometry_pkg::*;
    #(  parameter   cart_coord_t    LIGHT_ORIGIN                            = '{ default: '1 },
        parameter   int             PADDLE_COUNT                            = 2, 
        parameter   int             SEARCH_LATENCY                          = 9                    )(
        input       logic           clk,
        input       logic           frame_tick,
        input       polar_coord_t   paddle_surface_center       [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        input       polar_coord_t   paddle_normals              [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        
        output      dir_t           face_light_dir              [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        output      dir_t           face_normal_dir             [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        output      cart_coord_t    paddle_surface_center_cart  [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ]
    );
    localparam int TOTAL_PADDLE_FACES   = PADDLE_COUNT * 6;
    // localparam int TOTAL_SEARCH_LATENCY = TOTAL_PADDLE_FACES * SEARCH_LATENCY;
    // localparam int MODULE_LATENCY       = TOTAL_SEARCH_LATENCY + TOTAL_PADDLE_FACES;

    logic [ 2                                   : 0 ]   face;
    logic [ $clog2(PADDLE_COUNT)            - 1 : 0 ]   paddle; 
    logic [ $clog2(2*TOTAL_PADDLE_FACES)    - 1 : 0 ]   prev_search, search;
    angle_t                                             light_theta             [ 0 : PADDLE_COUNT  - 1 ][ 0 : 6 - 1 ];
    angle_t                                             light_phi               [ 0 : PADDLE_COUNT  - 1 ][ 0 : 6 - 1 ];
    always_ff @( posedge clk ) begin 
        if (frame_tick) begin 
            {prev_search, search, paddle, face} <= '0;
        end else begin 
            prev_search <= search;
            if (search >= 2*TOTAL_PADDLE_FACES && prev_search >= 2*TOTAL_PADDLE_FACES) begin 
                if (paddle >= PADDLE_COUNT - 1) begin 
                    paddle <= (face == 5) ? '0 : paddle;
                end else begin 
                    paddle <= (face == 5) ? paddle + 1 : paddle;
                end
                face  <= (face < 5) ? face + 1 : '0;
                face_light_dir[paddle][face]     <= '{ theta: light_theta[paddle][face],            phi: light_phi[paddle][face]};
                if (paddle_normals[paddle][theta].radius > dist_t'(0)) begin
                    face_normal_dir[paddle][face]   <= '{ theta: paddle_normals[paddle][face].theta,   phi: paddle_normals[paddle][face].phi};
                end else begin
                    face_normal_dir[paddle][face]   <= '{ theta: paddle_normals[paddle][face].theta + PI,   phi: paddle_normals[paddle][face].phi + PI};
                end
            end else begin 
                search <= (search_timing_reg[ SEARCH_LATENCY - 1 ] == 1'b1) ? search + 1 : search;
                if (search[1] ^ prev_search[1]) begin 
                    light_theta[paddle][face]   <= found_theta;
                    light_phi[paddle][face]     <= found_phi;
                    if (paddle >= PADDLE_COUNT - 1) begin 
                        paddle <= (face == 5) ? '0 : paddle;
                    end else begin 
                        paddle <= (face == 5) ? paddle + 1 : paddle;
                    end
                    face  <= (face < 5) ? face + 1 : '0;
                    paddle_surface_center_cart[paddle][face] <= polar_to_cart(paddle_surface_center[paddle][face]);
                end
            end
        end
    end

    logic [ SEARCH_LATENCY : 0 ] search_timing_reg; // TODO: check timing here
    always_ff @(posedge clk) if ( frame_tick == 1'b1 ) begin 
            search_timing_reg <= { 1'b1, (SEARCH_LATENCY)'(0) };
        end else begin
            search_timing_reg <= { search_timing_reg[0], search_timing_reg[ SEARCH_LATENCY : 1 ] };
        end

    angle_t found_phi, found_theta;
    dir_search_3d #(
        .THETA_LOWER_BOUND(angle_t'(0)),
        .THETA_UPPER_BOUND(angle_t'(PI + (PI - 1))),
        .PHI_LOWER_BOUND(angle_t'(0)),
        .PHI_UPPER_BOUND(angle_t'(PI + (PI - 1)))          ) find_paddle_lighting (
        .clk,
        .origin(LIGHT_ORIGIN),
        .destination(paddle_surface_center_cart[paddle][face]), // front, left, up, right, down, back
        .search_tick(search_timing_reg[ SEARCH_LATENCY ]),

        .theta(found_theta),
        .phi(found_phi)
    );
endmodule
