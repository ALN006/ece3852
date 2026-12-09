/* verilator lint_off PINCONNECTEMPTY */

module paddle_plot_face 
    import geometry_pkg::*;
    #(  parameter   int                                         PADDLE_COUNT    = 2,
        parameter   cart_coord_2d_t                             MAX_DRAW        = '{x: dist_t'(1024), y: dist_t'(1024)}  )(
        input       logic                                       clk,
        input       cart_coord_2d_t                             screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t                             draw,
        input       cart_coord_t                                paddle_normals  [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], 
        output      logic [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ] plot_face
    );
    localparam int DIVIDE_LATENCY = DIST_WIDTH * 2;
    localparam int EXTRA_PIPELINE_STAGES = 1; // extra cycle to make sure the divider gets good values
    localparam int LANE_SEL_VAR_WIDTH = (DIVIDE_LATENCY > 1) ? $clog2(DIVIDE_LATENCY) : 1; 
    localparam int LOOKAHEAD = DIVIDE_LATENCY + EXTRA_PIPELINE_STAGES;

    logic [ LANE_SEL_VAR_WIDTH - 1 : 0 ] lane;
    always_ff @( posedge clk ) lane <= (lane < LANE_SEL_VAR_WIDTH'(DIVIDE_LATENCY - 1)) ? lane + 1 : '0;


    cart_coord_2d_t future_draw;
    forward_index_2d #(
        .INDEX_1D(dist_t),
        .LOOKAHEAD(LOOKAHEAD),
        .BOUND1(MAX_DRAW.x + dist_t'(1)), .BOUND2(MAX_DRAW.y + dist_t'(1))              ) future_draw_coords (
        .x(draw.x), .y(draw.y),

        .fwd_x(future_draw.x), .fwd_y(future_draw.y)
    );

    logic signed [ DIST_WIDTH - 1 : 0 ] dividends   [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    logic signed [ DIST_WIDTH - 1 : 0 ] divisors    [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              x1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              y1          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    dist_t                              y2          [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    always_ff @(posedge clk) begin : calc_x_offsets_to_intersection_point_on_edge
        for (int k = 0; k < DIVIDE_LATENCY; k++) begin    
            for (int i = 0; i < PADDLE_COUNT; i++) begin // test 0-1, 1-2, 2-3, 3-0, 4-5, 5-6, 6-7, 7-4, 0-4, 1-5, 2-6, 3-7
                for (int j = 0; j < 8; j++) begin // I don't love my notation here, but it's still slightly more compact than straight up defining each of the 12 case individually
                    if (lane == k) begin    
                        if (j != 3 && j != 7) begin 
                            // define vertex connections of inner rectangle
                            dividends[i][j] <= (screen_vertices[i][j+1].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[i][j] <= screen_vertices[i][j+1].y - screen_vertices[i][j].y;
                            
                            x1[i][j] <= screen_vertices[i][j].x;
                            y1[i][j] <= screen_vertices[i][j].y;
                            y2[i][j] <= screen_vertices[i][j+1].y;

                            if (j < 4) begin
                                // define connections between inner and outer rectangle vertices
                                dividends[i][j+8] <= (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                                divisors[i][j+8] <= screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                                x1[i][j+8] <= screen_vertices[i][j].x;
                                y1[i][j+8] <= screen_vertices[i][j].y;
                                y2[i][j+8] <= screen_vertices[i][j+4].y;
                            end
                        end else begin
                            // define special case vertex connection of outer rectangle
                            dividends[i][j] <= (screen_vertices[i][j-3].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[i][j] <= screen_vertices[i][j-3].y - screen_vertices[i][j].y;

                            x1[i][j] <= screen_vertices[i][j].x;
                            y1[i][j] <= screen_vertices[i][j].y;
                            y2[i][j] <= screen_vertices[i][j-3].y;


                            // TODO: make sure we indeed don't need this here
                            // define connections between inner and outer rectangle vertices
                            // dividends[k][i][j+8] <= (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            // divisors[k][i][j+8] <= screen_vertices[i][j+4].y - screen_vertices[i][j].y;
                        end
                    end
                end
            end
        end
    end


    // assign done = ((individual_done == '1) && (busy == '0)); // check if every division is done
    logic [DIST_WIDTH-1:0] quotients [0:PADDLE_COUNT-1][0:12-1];
    
    dist_t count_cycles; // not really distances, just here to make logic sizes more symmetric
    dist_t shift_division;
    logic req_division;
    logic signed [DIST_WIDTH-1:0] dividends_in [0:PADDLE_COUNT-1][0:2-1];
    logic signed [DIST_WIDTH-1:0] divisors_in [0:PADDLE_COUNT-1][0:2-1];

    always_ff @(posedge clk) begin
        if (draw.x < 640) begin
            {count_cycles, shift_division, req_division} <= '0;
        end else begin
            for (int i = 0; i < PADDLE_COUNT; i++) begin
                for (int j = 0; j < PADDLE_COUNT; j++) begin
                    if (individual_done[i][j] && ~busy[i][j]) begin // TODO: fix this logic w/ the updated
                        // counter support
                        shift_division <= shift_division + 1;
                        count_cycles <= 1'b0;
                        req_division <= 1'b1;

                        // setting up inputs
                        dividends_in[i][j] = dividends[i][j*6 + shift_division];
                        divisors_in[i][j] = divisors[i][j*6 + shift_division];

                        // setting up outputs
                        quotients[i][j*6 + shift_division] = quotients_out[i][j];
                    end else begin
                        req_division <= 1'b0;
                    end
                end
            end
        end
    end

    logic [PADDLE_COUNT-1:0][12-1:0] busy;
    logic [PADDLE_COUNT-1:0][12-1:0] individual_done;
    
    logic signed [DIST_WIDTH-1:0] quotients_out [0:PADDLE_COUNT-1][0:2-1];
    dist_t last_future_draw;
    always_ff @(posedge clk) last_future_draw <= future_draw.y;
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

                plot_face[i][1:6-1] = '0;
            end else if (consider_face[i][1] && ({1'b0, lines_intercepted[i][2]} + {1'b0, lines_intercepted[i][6]} + {1'b0, lines_intercepted[i][10]} + {1'b0, lines_intercepted[i][11]} == 2'd2)) begin
                plot_face[i][1] = 1'b1;

                {plot_face[i][0], plot_face[i][2:6-1]} = '0;
            end else if (consider_face[i][2] && ({1'b0, lines_intercepted[i][3]} + {1'b0, lines_intercepted[i][7]} + {1'b0, lines_intercepted[i][8]} + {1'b0, lines_intercepted[i][11]} == 2'd2)) begin
                plot_face[i][2] = 1'b1;

                {plot_face[i][0:1], plot_face[i][3:6-1]} = '0;
            end else if (consider_face[i][3] && ({1'b0, lines_intercepted[i][0]} + {1'b0, lines_intercepted[i][4]} + {1'b0, lines_intercepted[i][8]} + {1'b0, lines_intercepted[i][9]} == 2'd2)) begin
                plot_face[i][3] = 1'b1;

                {plot_face[i][0:2], plot_face[i][4:6-1]} = '0;
            end else if (consider_face[i][4] && ({1'b0, lines_intercepted[i][1]} + {1'b0, lines_intercepted[i][5]} + {1'b0, lines_intercepted[i][9]} + {1'b0, lines_intercepted[i][10]} == 2'd2)) begin
                plot_face[i][4] = 1'b1;

                {plot_face[i][0:3], plot_face[5]} = '0;
            end else if (consider_face[i][5] && ({1'b0, lines_intercepted[i][4]} + {1'b0, lines_intercepted[i][5]} + {1'b0, lines_intercepted[i][6]} + {1'b0, lines_intercepted[i][7]} == 2'd2)) begin
                plot_face[i][5] = 1'b1;

                plot_face[i][0:4] = '0;
            end
        end
    end
endmodule
/* verilator lint_on PINCONNECTEMPTY */
