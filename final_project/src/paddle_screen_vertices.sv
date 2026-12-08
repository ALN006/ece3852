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

    dist_t count_clock_cycles;
    dist_t count_div_cycles; // not really distances, just here to make logic sizes more symmetric
    logic switch_paddle;
    logic send_x;
    logic [7:0] i, j;
    logic req_division;
    logic last_frame_tick;
    dist_t vertices_wrt_eye_in;
    dist_t vertices_wrt_eye_z;
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_x [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_y [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    logic halted;

    always_ff @(posedge clk) begin
        if (~last_frame_tick && frame_tick && halted) begin
            {switch_paddle, req_division, send_x, count_div_cycles, halted} <= '0;
            vertices_wrt_eye_in <= vertices_wrt_eye[0][0].x;
        end else begin
            if (divider_done && ~divider_busy) begin
                vertices_wrt_eye_z <= vertices_wrt_eye[switch_paddle][count_div_cycles].z;
                if (send_x) begin
                    vertices_wrt_eye_in <= vertices_wrt_eye[switch_paddle][count_div_cycles].x;
                    send_x <= 1'b0;
                end else begin
                    vertices_wrt_eye_in <= vertices_wrt_eye[switch_paddle][count_div_cycles].y;
                    send_x <= 1'b1;
                end
                if (count_clock_cycles == DIST_WIDTH * 2) begin
                    if (count_div_cycles == 7) begin // these changes take effect on the NEXT cycle
                        count_div_cycles <= '0;
                        switch_paddle <= ~switch_paddle;
                    end else begin
                        count_div_cycles <= count_div_cycles + 1;
                    end
                    count_clock_cycles <= '0;
                    req_division = 1'b1;
                    if (switch_paddle && count_div_cycles == 7) begin // halted takes effect on the NEXT cycle
                        halted <= 1'b1;
                    end
                end
            end else begin
                count_clock_cycles <= count_clock_cycles + 1;
                req_division = 1'b0;
            end
        end
    end


    // always_ff @(posedge clk) begin
    //     if (draw.x < 640) begin
    //         {count_cycles, shift_division, req_division} <= '0;
    //     end else begin
    //         for (int i = 0; i < PADDLE_COUNT; i++) begin
    //             for (int j = 0; j < PADDLE_COUNT; j++) begin
    //                 if (individual_done[i][j] && ~busy[i][j]) begin // TODO: fix this logic w/ the updated
    //                     // counter support
    //                     shift_division <= shift_division + 1;
    //                     count_cycles <= 1'b0;
    //                     req_division <= 1'b1;

    //                     // setting up inputs
    //                     dividends_in[i][j] = dividends[i][j*6 + shift_division];
    //                     divisors_in[i][j] = divisors[i][j*6 + shift_division];

    //                     // setting up outputs
    //                     quotients[i][j*6 + shift_division] = quotients_out[i][j];
    //                 end else begin
        //                 req_division <= 1'b0;
        //             end
    //             end
    //         end
    //     end
    // end



    // generate
    //     for (genvar i = 0; i < PADDLE_COUNT; i++) begin: similar_triangle_calcs
    //         for (genvar j = 0; j < 8; j++) begin: calc_cols
    
    logic divider_done;
    logic divider_busy;
    divider #(
        .INPUT_WIDTH(DIST_WIDTH*2)
    ) paddle_division_x (
        .dividend(vertices_wrt_eye_in * dist_t'(1 << LOG_EYE_DISTANCE)),
        .divisor((DIST_WIDTH*2)'(vertices_wrt_eye_z)),
        .clk,
        .req(frame_tick),
        .rst_n(1'b1), // TODO: consider passing a real signal
        .is_signed(1'b1),

        .quotient(screen_vertices_out),
        .done(),
        .busy(),
        .div_by_zero(),
        .remainder()
    );
                // divider #(
                //     .INPUT_WIDTH(DIST_WIDTH*2)
                // ) paddle_division_y (
                //     .dividend(vertices_wrt_eye[i][j].y * dist_t'(1 << LOG_EYE_DISTANCE)),
                //     .divisor((DIST_WIDTH*2)'(vertices_wrt_eye[i][j].z)),
                //     .clk,
                //     .req(frame_tick),
                //     .rst_n(1'b1), // TODO: consider passing a real signal
                //     .is_signed(1'b1),

                //     .quotient(screen_vertices_y[i][j]),
                //     .done(),
                //     .busy(),
                //     .div_by_zero(),
                //     .remainder()
                // );
    //         end
    //     end
    // endgenerate
endmodule
