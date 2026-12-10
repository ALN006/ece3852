/* verilator lint_off PINCONNECTEMPTY */

module paddle_plot_face 
    import geometry_pkg::*;
    #(  parameter   int                                         PADDLE_COUNT    = 2,
        parameter   cart_coord_2d_t                             MAX_DRAW        = '{x: dist_t'(1024), y: dist_t'(1024)}  )(
        input       logic                                       clk,
        input       cart_coord_2d_t                             screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t                             draw,
        input       cart_coord_t                                paddle_normals  [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], 
        output      logic [ PADDLE_COUNT - 1 : 0 ][ 6 - 1 : 0 ] plot_face
    );
    localparam int DIVIDE_LATENCY = DIST_WIDTH * 2;
    localparam int EXTRA_PIPELINE_STAGES = 1; // extra cycle to make sure the divider gets good values
    localparam int LOOKAHEAD = DIVIDE_LATENCY + EXTRA_PIPELINE_STAGES;

    dist_t future_draw_y;
    forward_index_2d #(
        .INDEX_1D(dist_t),
        .LOOKAHEAD(LOOKAHEAD),
        .BOUND1(MAX_DRAW.x + dist_t'(1)), .BOUND2(MAX_DRAW.y + dist_t'(1))              ) future_draw_coords (
        .x(draw.x), .y(draw.y),

        .fwd_x(), .fwd_y(future_draw_y)
    );

    logic signed [ 2 * DIST_WIDTH - 1 : 0 ] dividends   [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    logic signed [ 2 * DIST_WIDTH - 1 : 0 ] divisors    [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              x1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              y1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              y2          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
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
    logic [DIST_WIDTH-1:0] quotients [0:PADDLE_COUNT-1][0:12-1];
    
    dist_t shift_division;
    logic req_division;
    logic signed [2*DIST_WIDTH-1:0] dividends_in [0:PADDLE_COUNT-1][0:2-1];
    logic signed [2*DIST_WIDTH-1:0] divisors_in [0:PADDLE_COUNT-1][0:2-1];

    always_ff @(posedge clk) begin
        if (draw.x < 640) begin
            {shift_division, req_division} <= '0;
        end else begin
            for (int i = 0; i < PADDLE_COUNT; i++) begin
                for (int j = 0; j < PADDLE_COUNT; j++) begin
                    if (individual_done[i][j] && ~busy[i][j]) begin // TODO: fix this logic w/ the updated
                        // counter support
                        shift_division <= shift_division + 1;
                        req_division <= 1'b1;

                        // setting up inputs
                        dividends_in[i][j] <= dividends[i][j*6 + int'(shift_division)];
                        divisors_in[i][j] <= divisors[i][j*6 + int'(shift_division)];

                        // setting up outputs
                        quotients[i][j*6 + int'(shift_division)] <= quotients_out[i][j][DIST_WIDTH-1:0];
                    end else begin
                        req_division <= 1'b0;
                    end
                end
            end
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
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .req(req_division),
                    .is_signed(1'b1),
                    .dividend(dividends_in[i][j]),
                    .divisor(divisors_in[i][j]),

                    .busy(busy[i][j]),
                    .done(individual_done[i][j]),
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
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 6; j++) consider_face[i][j] = (paddle_normals[i][j].z < 0) ? 1'b1 : 1'b0;
            // lines_intercepted handle the pipelining, plot_face will thus be assessed within the scope of the pipeline
            if (consider_face[i][0] && ({1'b0, lines_intercepted[i][0]} + {1'b0, lines_intercepted[i][1]} + {1'b0, lines_intercepted[i][2]} + {1'b0, lines_intercepted[i][3]} == 2'd2)) begin
                plot_face[i][0] = 1'b1;

                plot_face[i][6-1:0] = '0;
            end else if (consider_face[i][1] && ({1'b0, lines_intercepted[i][2]} + {1'b0, lines_intercepted[i][6]} + {1'b0, lines_intercepted[i][10]} + {1'b0, lines_intercepted[i][11]} == 2'd2)) begin
                plot_face[i][1] = 1'b1;

                {plot_face[i][0], plot_face[i][6-1:2]} = '0;
            end else if (consider_face[i][2] && ({1'b0, lines_intercepted[i][3]} + {1'b0, lines_intercepted[i][7]} + {1'b0, lines_intercepted[i][8]} + {1'b0, lines_intercepted[i][11]} == 2'd2)) begin
                plot_face[i][2] = 1'b1;

                {plot_face[i][1:0], plot_face[i][6-1:3]} = '0;
            end else if (consider_face[i][3] && ({1'b0, lines_intercepted[i][0]} + {1'b0, lines_intercepted[i][4]} + {1'b0, lines_intercepted[i][8]} + {1'b0, lines_intercepted[i][9]} == 2'd2)) begin
                plot_face[i][3] = 1'b1;

                {plot_face[i][2:0], plot_face[i][6-1:4]} = '0;
            end else if (consider_face[i][4] && ({1'b0, lines_intercepted[i][1]} + {1'b0, lines_intercepted[i][5]} + {1'b0, lines_intercepted[i][9]} + {1'b0, lines_intercepted[i][10]} == 2'd2)) begin
                plot_face[i][4] = 1'b1;

                {plot_face[i][3:0], plot_face[i][5]} = '0;
            end else if (consider_face[i][5] && ({1'b0, lines_intercepted[i][4]} + {1'b0, lines_intercepted[i][5]} + {1'b0, lines_intercepted[i][6]} + {1'b0, lines_intercepted[i][7]} == 2'd2)) begin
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
