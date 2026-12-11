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
    cart_coord_t vertex_wrt_eye;
    always_comb vertex_wrt_eye = trunc_sub(polar_to_cart(paddle_vertices[paddle][vertex]), eye);

    logic [ 2                           : 0 ]   vertex;
    logic                                       find_x;
    logic [ $clog2(PADDLE_COUNT) - 1    : 0 ]   paddle;
    logic                                       req_division;
    always_ff @(posedge clk) begin
        case({frame_tick, divider_done, divider_busy})
            3'b000: {req_division, {vertex, find_x}, paddle} <= { 1'b0, {vertex, find_x},           paddle                              }; 
            3'b001: {req_division, {vertex, find_x}, paddle} <= { 1'b0, {vertex, find_x},           paddle                              }; 
            3'b010: {req_division, {vertex, find_x}, paddle} <= { 1'b1, ({vertex, find_x} + 4'd1),  ({vertex, find_x} == 4'hF) ? paddle + 1'd1 : paddle }; 
            3'b011: {req_division, {vertex, find_x}, paddle} <= { 1'b0, {vertex, find_x},           paddle                              }; // impossible 
            3'b100: {req_division, {vertex, find_x}, paddle} <= { 1'b1, 4'h0,                       ($clog2(PADDLE_COUNT))'(0)          }; 
            3'b101: {req_division, {vertex, find_x}, paddle} <= { 1'b1, 4'h0,                       ($clog2(PADDLE_COUNT))'(0)          }; 
            3'b110: {req_division, {vertex, find_x}, paddle} <= { 1'b1, 4'h0,                       ($clog2(PADDLE_COUNT))'(0)          }; 
            3'b111: {req_division, {vertex, find_x}, paddle} <= { 1'b1, 4'h0,                       ($clog2(PADDLE_COUNT))'(0)          }; // impossible
        endcase
        if (divider_done) begin
            if (find_x) begin 
                screen_vertices[paddle][vertex].x <= (DIST_WIDTH)'(screen_vertices_out);
            end else begin 
                screen_vertices[paddle][vertex].y <= (DIST_WIDTH)'(screen_vertices_out);
            end
        end
    end

    logic divider_done; // TODO: have nick explain the seprate existance of these signals in the report
    logic divider_busy;
    logic [ DIST_WIDTH*2 - 1 : 0 ] screen_vertices_out;
    divider #(
        .INPUT_WIDTH(DIST_WIDTH*2)
    ) paddle_division_x (
        .dividend(((find_x) ? dist_sq_t'(vertex_wrt_eye.x) : dist_sq_t'(vertex_wrt_eye.y)) * dist_sq_t'(1 << LOG_EYE_DISTANCE)),
        .divisor(dist_sq_t'(vertex_wrt_eye.z)),
        .clk,
        .req(req_division),
        .rst_n(~frame_tick), // TODO: consider passing a real signal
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
