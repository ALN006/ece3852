
module paddle_screen_vertices
    import geometry_pkg::*;
    #(
        parameter int LOG_EYE_DISTANCE = 10,
        parameter int PADDLE_COUNT = 2
    )(
        input cart_coord_t vertices [0:PADDLE_COUNT-1][0:8-1],
        input cart_coord_2d_t eye_xy,
        input logic frame_tick,

        output cart_coord_2d_t screen_vertices[0:PADDLE_COUNT-1][0:8-1],
    );
    
    cart_coord_t eye_to_vertices[0:PADDLE_COUNT-1][0:8-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 8; j++) begin
                eye_to_vertices[i][j] = '{
                    x: vertices[i][j].x - eye_xy.x,
                    y: vertices[i][j].y - eye_xy.y,
                    z: vertices[i][j].z - TOP_LEFT.z + 2**LOG_EYE_DISTANCE   // 2^LOG_EYE_DISTANCE will be positive, but the coordinate is actually negative, so the double negative becomes positive                
                }; // when solving, multiply first, THEN divide
            end
        end
    end

    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin: similar_triangle_calcs
            for (genvar j = 0; j < 8; j++) begin: calc_cols
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                ) paddle_division_x (
                    .dividend(eye_to_vertices[i][j].x * 2**LOG_EYE_DISTANCE),
                    .divisor(2**LOG_EYE_DISTANCE + eye_to_vertices[i][j].z),
                    .clk,
                    .req(frame_tick),
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .is_signed(1'b1),

                    .quotient(screen_vertices[i][j].x),
                    .done(),
                    .busy(),
                    .div_by_zero(),
                    .remainder()
                );

                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                ) paddle_division_y (
                    .dividend(eye_to_vertices[i][j].y * 2**LOG_EYE_DISTANCE),
                    .divisor(2**LOG_EYE_DISTANCE + eye_to_vertices[i][j].z),
                    .clk,
                    .req(frame_tick),
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .is_signed(1'b1),

                    .quotient(screen_vertices[i][j].y),
                    .done(),
                    .busy(),
                    .div_by_zero(),
                    .remainder()
                );
            end
        end
    endgenerate
endmodule