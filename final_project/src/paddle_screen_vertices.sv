/* verilator lint_off PINCONNECTEMPTY */
module paddle_screen_vertices
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE    = 10,
        parameter   int             PADDLE_COUNT        = 2          )(
        input       logic           clk,
        input       cart_coord_t    vertices        [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t eye_xy,
        input       logic           frame_tick,

        output      cart_coord_2d_t screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ]
    );
    cart_coord_t vertices_wrt_eye [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        for (int j = 0; j < 8; j++) begin 
            vertices_wrt_eye[i][j] =  trunc_sub(vertices[i][j] , '{
                x: eye_xy.x,
                y: eye_xy.y,
                z: TOP_LEFT.z - dist_t'(1 << LOG_EYE_DISTANCE)            
            });
            screen_vertices[i][j].x = dist_t'(screen_vertices_x[i][j]);
            screen_vertices[i][j].y = dist_t'(screen_vertices_y[i][j]);
        end
    end

    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_x [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_y [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin: similar_triangle_calcs
            for (genvar j = 0; j < 8; j++) begin: calc_cols
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                ) paddle_division_x (
                    .dividend(vertices_wrt_eye[i][j].x * dist_t'(1 << LOG_EYE_DISTANCE)),
                    .divisor((DIST_WIDTH*2)'(vertices_wrt_eye[i][j].z)),
                    .clk,
                    .req(frame_tick),
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .is_signed(1'b1),

                    .quotient(screen_vertices_x[i][j]),
                    .done(),
                    .busy(),
                    .div_by_zero(),
                    .remainder()
                );
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                ) paddle_division_y (
                    .dividend(vertices_wrt_eye[i][j].y * dist_t'(1 << LOG_EYE_DISTANCE)),
                    .divisor((DIST_WIDTH*2)'(vertices_wrt_eye[i][j].z)),
                    .clk,
                    .req(frame_tick),
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .is_signed(1'b1),

                    .quotient(screen_vertices_y[i][j]),
                    .done(),
                    .busy(),
                    .div_by_zero(),
                    .remainder()
                );
            end
        end
    endgenerate
endmodule
