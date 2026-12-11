/* verilator lint_off PINCONNECTEMPTY */

module paddle_plot_face 
    import geometry_pkg::*;
    #(  parameter   int                                         PADDLE_COUNT    = 2,
        parameter   cart_coord_2d_t                             MAX_DRAW        = '{x: dist_t'(1024), y: dist_t'(1024)}  )(
        input       logic                                       clk,
        input       logic                                       frame_tick,
        input       cart_coord_2d_t                             screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t                             draw,
        input       polar_coord_t                               paddle_normals  [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], 
        output      logic [ PADDLE_COUNT - 1 : 0 ][ 6 - 1 : 0 ] plot_face
    );
    dist_t future_draw_y;
    assign future_draw_y = ((draw.x > MAX_DRAW.x + 1) && (draw.y < MAX_DRAW.y + 1)) ? draw.y + 1 : draw.y;

    logic signed [ 2 * DIST_WIDTH - 1 : 0 ] dividends   [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    logic signed [ 2 * DIST_WIDTH - 1 : 0 ] divisors    [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                                  x1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                                  y1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                                  y2          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    always_ff @(posedge clk) begin : calc_x_offsets_to_intersection_point_on_edge  
        for (int i = 0; i < PADDLE_COUNT; i++) begin // test 0-1, 1-2, 2-3, 3-0, 4-5, 5-6, 6-7, 7-4, 0-4, 1-5, 2-6, 3-7
            for (int j = 0; j < 8; j++) begin
                if (draw.x == 640) begin    
                    // define vertex connections of inner rectangle
                    dividends[i][j] <= ((2*DIST_WIDTH)'(screen_vertices[i][(j+1)%4 + j/4].x) - (2*DIST_WIDTH)'(screen_vertices[i][j].x)) * ((2*DIST_WIDTH)'(future_draw_y) - (2*DIST_WIDTH)'(screen_vertices[i][j].y));
                    divisors[i][j] <= (2*DIST_WIDTH)'(screen_vertices[i][(j+1)%4 + j/4].y) - (2*DIST_WIDTH)'(screen_vertices[i][j].y);
                    
                    x1[i][j] <= screen_vertices[i][j].x;
                    y1[i][j] <= screen_vertices[i][j].y;
                    y2[i][j] <= screen_vertices[i][(j+1)%4 + j/4].y;

                    if (j < 4) begin
                        // define connections between inner and outer rectangle vertices
                        dividends[i][j+8] <= ((2*DIST_WIDTH)'(screen_vertices[i][j+4].x) - (2*DIST_WIDTH)'(screen_vertices[i][j].x)) * ((2*DIST_WIDTH)'(future_draw_y) - (2*DIST_WIDTH)'(screen_vertices[i][j].y));
                        divisors[i][j+8] <= (2*DIST_WIDTH)'(screen_vertices[i][j+4].y) - (2*DIST_WIDTH)'(screen_vertices[i][j].y);

                        x1[i][j+8] <= screen_vertices[i][j].x;
                        y1[i][j+8] <= screen_vertices[i][j].y;
                        y2[i][j+8] <= screen_vertices[i][j+4].y;
                    end
                end
            end
        end
    end


    // assign done = ((individual_done == '1) && (busy == '0)); // check if every division is done
    logic signed [DIST_WIDTH-1:0] quotients [0:PADDLE_COUNT-1][0:12-1];
    
    dist_t shift_division;
    logic req_division;
    logic first_cycle;
    logic [5:0] count_cycles;
    logic signed [2*DIST_WIDTH-1:0] dividends_in [0:PADDLE_COUNT-1][0:2-1];
    logic signed [2*DIST_WIDTH-1:0] divisors_in [0:PADDLE_COUNT-1][0:2-1];

    always_ff @(posedge clk) begin
        first_cycle <= (draw.x == 640);
        if (draw.x < 640) begin
            {shift_division, req_division, count_cycles} <= '0;
        end else begin
            for (int i = 0; i < PADDLE_COUNT; i++) begin
                for (int j = 0; j < 2; j++) begin
                    // if ((individual_done[i][j] && ~busy[i][j]) || first_cycle) begin // TODO: fix this logic w/ the updated
                    if (count_cycles == DIST_WIDTH*2 && shift_division < 6) begin   
                        // counter support
                        count_cycles <= '0;
                        shift_division <= shift_division + 1;
                        req_division <= 1'b1;

                        // setting up inputs
                        dividends_in[i][j] <= dividends[i][j*6 + int'(shift_division)];
                        divisors_in[i][j] <= divisors[i][j*6 + int'(shift_division)];

                        // setting up outputs
                        quotients[i][j*6 + int'(shift_division)] <= quotients_out[i][j][DIST_WIDTH-1:0];
                    end else if (count_cycles == 0 && shift_division != 0) begin
                        quotients[i][j*6 + int'(shift_division-1)] <= quotients_out[i][j][DIST_WIDTH-1:0];
                    end else begin
                        req_division <= 1'b0;
                        count_cycles <= count_cycles + 1;
                    end
                end
            end
            first_cycle <= 1'b0;
        end
    end

    logic [PADDLE_COUNT-1:0][12-1:0] busy;
    logic [PADDLE_COUNT-1:0][12-1:0] individual_done;
    
    logic signed [2*DIST_WIDTH-1:0] quotients_out [0:PADDLE_COUNT-1][0:2-1];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin : face_divide_by_paddle
            for (genvar j = 0; j < 2; j++) begin : face_control_two_dividers
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                )  paddle_division  (
                    .clk,
                    .rst_n(frame_tick), // TODO: consider passing a real signal
                    .req(req_division),
                    .is_signed(1'b1),
                    .dividend(dividends_in[i][j]),
                    .divisor(divisors_in[i][j]),

                    // .busy(busy[i][j]),
                    // .done(individual_done[i][j]),
                    .busy(),
                    .done(),
                    .div_by_zero(),
                    .quotient(quotients_out[i][j]),
                    .remainder()
                );
            end
        end
    endgenerate

    // TODO: determine the draw sequence for this stuff. Expand x1/y1/y2 to a pipelined structure?
    logic lines_intercepted [0:PADDLE_COUNT-1][0:12-1];
    always_ff @(posedge clk) begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 12; j++) begin
                // TODO: fix this logic with the new structure of done and busy
                if (draw.x < 640 && ((y1[i][j] > draw.y) ^ (y2[i][j] > draw.y) && (draw.x < quotients[i][j] + x1[i][j]))) begin
                    lines_intercepted[i][j] <= 1'b1;
                end else begin
                    lines_intercepted[i][j] <= 1'b0;
                end
            end
        end
    end

    logic consider_face [0:PADDLE_COUNT-1][0:6-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin // TODO: consider negative radius & claude's fix
            for (int j = 0; j < 6; j++) begin
                if (paddle_normals[i][j].radius > 0) begin
                    consider_face[i][j] = ((3  * HALF_PI <= paddle_normals[i][j].phi) && (paddle_normals[i][j].phi >= HALF_PI)) ? 1'b1 : 1'b0;
                end else begin
                    consider_face[i][j] = ((3  * HALF_PI >= paddle_normals[i][j].phi) && (paddle_normals[i][j].phi <= HALF_PI)) ? 1'b1 : 1'b0;
                end
            end  
            // lines_intercepted handle the pipelining, plot_face will thus be assessed within the scope of the pipeline
            if (consider_face[i][0] && (lines_intercepted[i][0] ^ lines_intercepted[i][1] ^ lines_intercepted[i][2] ^ lines_intercepted[i][3])) begin
                plot_face[i][0] = 1'b1;
                plot_face[i][6-1:1] = '0;
            end else if (consider_face[i][1] && ( lines_intercepted[i][2] ^ lines_intercepted[i][6] ^ lines_intercepted[i][10] ^ lines_intercepted[i][11])) begin
                plot_face[i][1] = 1'b1;
                {plot_face[i][0], plot_face[i][6-1:2]} = '0;
            end else if (consider_face[i][2] && (lines_intercepted[i][3] ^ lines_intercepted[i][7] ^ lines_intercepted[i][8] ^ lines_intercepted[i][11])) begin
                plot_face[i][2] = 1'b1;
                {plot_face[i][1:0], plot_face[i][6-1:3]} = '0;
            end else if (consider_face[i][3] && (lines_intercepted[i][0] ^ lines_intercepted[i][4] ^ lines_intercepted[i][8] ^ lines_intercepted[i][9])) begin
                plot_face[i][3] = 1'b1;
                {plot_face[i][2:0], plot_face[i][6-1:4]} = '0;
            end else if (consider_face[i][4] && (lines_intercepted[i][1] ^ lines_intercepted[i][5] ^ lines_intercepted[i][9] ^ lines_intercepted[i][10])) begin
                plot_face[i][4] = 1'b1;
                {plot_face[i][3:0], plot_face[i][5]} = '0;
            end else if (consider_face[i][5] && (lines_intercepted[i][4] ^ lines_intercepted[i][5] ^ lines_intercepted[i][6] ^ lines_intercepted[i][7])) begin
                plot_face[i][5] = 1'b1;
                plot_face[i][4:0] = '0;
            end else begin
                plot_face[i] = '0;
            end
        end
    end
endmodule

// do the LUT counts change???

/* verilator lint_on PINCONNECTEMPTY */
