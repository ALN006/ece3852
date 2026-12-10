/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDSIGNAL */
module paddle_screen_vertices
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE    = 10,
        parameter   int             PADDLE_COUNT        = 2          )(
        input       logic           clk,
        input       polar_coord_t   vertices        [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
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
        end
    end

    int count_clock_cycles;
    logic [2:0] count_div_cycles; // not really distances, just here to make logic sizes more symmetric
    logic switch_paddle;
    logic send_x;
    logic req_division;
    logic last_frame_tick;
    dist_t vertices_wrt_eye_in;
    dist_t vertices_wrt_eye_z;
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
                    screen_vertices[switch_paddle][count_div_cycles].x <= dist_t'(screen_vertices_out);

                    send_x <= 1'b0;
                end else begin
                    vertices_wrt_eye_in <= vertices_wrt_eye[switch_paddle][count_div_cycles].y;
                    screen_vertices[switch_paddle][count_div_cycles].y <= dist_t'(screen_vertices_out);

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
                    req_division <= 1'b1;
                    if (switch_paddle && count_div_cycles == 7) begin // halted takes effect on the NEXT cycle
                        halted <= 1'b1;
                    end
                end
            end else begin
                count_clock_cycles <= count_clock_cycles + 1;
                req_division <= 1'b0;
            end
        end
        last_frame_tick <= frame_tick;
    end
    
    logic divider_done;
    logic divider_busy;
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_out;

    divider #(
        .INPUT_WIDTH(DIST_WIDTH*2)
    ) paddle_division_x (
        .dividend(vertices_wrt_eye_in * dist_t'(1 << LOG_EYE_DISTANCE)),
        .divisor((DIST_WIDTH*2)'(vertices_wrt_eye_z)),
        .clk,
        .req(req_division),
        .rst_n(1'b1), // TODO: consider passing a real signal
        .is_signed(1'b1),

        .quotient(screen_vertices_out),
        .done(divider_done),
        .busy(divider_busy),
        .div_by_zero(),
        .remainder()
    );
endmodule
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_on PINCONNECTEMPTY */
