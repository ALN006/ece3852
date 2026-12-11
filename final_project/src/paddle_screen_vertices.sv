/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDSIGNAL */
module paddle_screen_vertices
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE    = 10,
        parameter   int             PADDLE_COUNT        = 2          )(
        input       logic           clk,
        input       polar_coord_t   paddle_vertices        [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_t    eye,
        input       logic           frame_tick,

        output      cart_coord_2d_t screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ]
    );
    logic [ 2 : 0 ] count_div_cycles; // not really distances, just here to make logic sizes more symmetric
    logic           switch_paddle;
    logic           send_x;
    logic           req_division;
    dist_t          vertices_wrt_eye_in;
    dist_t          vertices_wrt_eye_z;

    cart_coord_t vertices_wrt_eye [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    always_comb vertices_wrt_eye[switch_paddle][count_div_cycles] = trunc_sub(polar_to_cart(paddle_vertices[switch_paddle][count_div_cycles]), eye);

    // always_ff @(posedge clk) case({frame_tick, divider_done, divider_busy})
    //         3'b000: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b0, switch_paddle, send_x, count_div_cycles };
    //         3'b001: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b0, switch_paddle, send_x, count_div_cycles };
    //         3'b010: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b1, }
    //         3'b100: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b1, 1'b0, 1'b0, 3'b000 };
    //         3'b101: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b1, 1'b0, 1'b0, 3'b000 };
    //         3'b110: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b1, 1'b0, 1'b0, 3'b000 };
    //         3'b111: { req_division, switch_paddle, send_x, count_div_cycles } = { 1'b1, 1'b0, 1'b0, 3'b000 };
    //     endcase
    always_ff @(posedge clk) begin
        if (frame_tick) begin
            {switch_paddle, send_x, count_div_cycles} <= '0;
            req_division <= '1;
        end else begin
            if (divider_done && ~divider_busy) begin
                vertices_wrt_eye_z <= vertices_wrt_eye[switch_paddle][count_div_cycles].z;
                if (send_x) begin
                    vertices_wrt_eye_in <= vertices_wrt_eye[switch_paddle][count_div_cycles].x;
                    if (count_div_cycles > 0) begin
                        screen_vertices[switch_paddle][count_div_cycles-1].y <= dist_t'(screen_vertices_out);
                    end else begin
                        screen_vertices[~switch_paddle][7].y <= dist_t'(screen_vertices_out);
                    end
                    send_x <= 1'b0;
                end else begin
                    vertices_wrt_eye_in <= vertices_wrt_eye[switch_paddle][count_div_cycles].y;
                    screen_vertices[switch_paddle][count_div_cycles].x <= dist_t'(screen_vertices_out);

                    send_x <= 1'b1;
                end
                if (count_div_cycles == 7) begin // these changes take effect on the NEXT cycle
                    switch_paddle <= ~switch_paddle;
                    count_div_cycles <= '0;
                end else begin
                    count_div_cycles <= count_div_cycles + 1;
                end
                req_division <= 1'b1;
            end else begin
                req_division <= 1'b0;
            end
        end
    end
    
    logic divider_done;
    logic divider_busy;
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_out;

    divider #(
        .INPUT_WIDTH(DIST_WIDTH*2)
    ) paddle_division_x (
        .dividend(vertices_wrt_eye_in * dist_t'(1 << LOG_EYE_DISTANCE)),
        .divisor(dist_sq_t'(vertices_wrt_eye_z)),
        .clk,
        .req(req_division),
        .rst_n(frame_tick), // TODO: consider passing a real signal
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
