import geometry_pkg::*;

module paddle_is_draw_on_surface #(
    parameter int PADDLE_COUNT = 2,
    parameter cart_coord_2d_t MAX_DRAW = '{x: dist_t'(1024), y: dist_t'(1024)}
)(
    input logic clk,
    input logic frame_tick,
    input cart_coord_2d_t screen_vertices,
    input cart_coord_2d_t draw,

    output logic [0:PADDLE_COUNT-1][0:6-1] plot_face,
    output logic done
)
    
    localparam int DIVIDE_LATENCY = DIST_WIDTH * 2;
    localparam int EXTRA_PIPELINE_STAGES = 1; // extra cycle to make sure the divider gets good values
    localparam int LANE_SEL_VAR_WIDTH = (SEARCH_LATENCY > 1) ? $clog2(SEARCH_LATENCY) : 1; 
    localparam int LOOKAHEAD = DIVIDE_LATENCY + EXTRA_PIPELINE_STAGES;

    logic [ LANE_SEL_VAR_WIDTH - 1 : 0 ] lane;
    always_ff @( posedge clk ) lane <= (lane < LANE_SEL_VAR_WIDTH'(SEARCH_LATENCY - 1)) ? lane + 1 : '0;


    cart_coord_2d_t future_draw;
    forward_index_2d #(
        .INDEX_1D(dist_t),
        .LOOKAHEAD(LOOKAHEAD),
        .BOUND1(MAX_DRAW.x + dist_t'(1)), .BOUND2(MAX_DRAW.y + dist_t'(1))              ) future_draw_coords (
        .x(draw.x), .y(draw.y),
        .fwd_x(future_draw.x), .fwd_y(future_draw.y)
    );

    logic signed [DIST_WIDTH-1:0] dividends     [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    logic signed [DIST_WIDTH-1:0] divisors      [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];

    dist_t x1 [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    dist_t y1 [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    dist_t y2 [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    
    always_ff @(posedge clk) begin
        for (int k = 0; k < DIVIDE_LATENCY; k++) begin    
            for (int i = 0; i < PADDLE_COUNT; i++) begin // test 0-1, 1-2, 2-3, 3-0, 4-5, 5-6, 6-7, 7-4, 0-4, 1-5, 2-6, 3-7
                for (int j = 0; j < 8; j++) begin // I don't love my notation here, but it's still slightly more compact than straight up defining each of the 12 case individually
                    if (lane == k) begin    
                        if (j != 3 && j != 7) begin 
                            // define vertex connections of inner rectangle
                            dividends[k][i][j] <= (screen_vertices[i][j+1].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[k][i][j] <= screen_vertices[i][j+1].y - screen_vertices[i][j].y;
                            
                            x1[k][i][j] <= screen_vertices[i][j].x;
                            y1[k][i][j] <= screen_vertices[i][j].y;
                            y2[k][i][j] <= screen_vertices[i][j+1].y;

                            // define connections between inner and outer rectangle vertices
                            dividends[k][i][j+8] <= (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[k][i][j+8] <= screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                            x1[k][i][j+8] <= screen_vertices[i][j].x;
                            y1[k][i][j+8] <= screen_vertices[i][j].y;
                            y2[k][i][j+8] <= screen_vertices[i][j+4].y;
                        end else begin
                            // define special case vertex connection of outer rectangle
                            dividends[k][i][j] <= (screen_vertices[i][j-3].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[k][i][j] <= screen_vertices[i][j-3].y - screen_vertices[i][j].y;

                            x1[k][i][j] <= screen_vertices[i][j].x;
                            y1[k][i][j] <= screen_vertices[i][j].y;
                            y2[k][i][j] <= screen_vertices[i][j-3].y;

                            // define connections between inner and outer rectangle vertices
                            dividends[k][i][j+8] <= (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (future_draw.y - screen_vertices[i][j].y);
                            divisors[k][i][j+8] <= screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                            x1[k][i][j] <= screen_vertices[i][j].x;
                            y1[k][i][j] <= screen_vertices[i][j].y;
                            y2[k][i][j] <= screen_vertices[i][j-3].y;
                        end
                    end
                end
            end
        end
    end

    logic [0:DIVIDE_LATENCY-1][PADDLE_COUNT-1:0][12-1:0] busy;
    logic [0:DIVIDE_LATENCY-1][PADDLE_COUNT-1:0][12-1:0] individual_done;
    logic done;
    assign done = ((individual_done == '1) && (busy == '0)); // check if every division is done
    logic [DIST_WIDTH-1:0] quotients [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    
    logic [ LANE_SEL_VAR_WIDTH - 1 : 0 ] last_lane;
    always_ff @(posedge clk) last_lane <= lane;
    generate
        for (genvar k = 0; k < DIVIDE_LATENCY; k++) begin
            for (genvar i = 0; i < PADDLE_COUNT; i++) begin
                for (genvar j = 0; j < 12; j++) begin
                    divider #(
                        .INPUT_WIDTH(DIST_WIDTH*2)
                    )(
                        .clk,
                        .rst_n(1'b1), // TODO: consider passing a real signal
                        .req(last_lane == k), // extra pipeline stage to make sure earlier inputs are all stable before starting
                        .is_signed(1'b1),
                        .dividend(dividends[k][i][j]),
                        .divisor(divisors[k][i][j]),

                        .busy(busy[k][i][j]),
                        .done(individual_done[k][i][j]),
                        .div_by_zero(),
                        .quotient(quotients[k][i][j]),
                        .remainder()
                    );
                end
            end
        end
    endgenerate

    // TODO: determine the draw sequence for this stuff. Expand x1/y1/y2 to a pipelined structure?
    logic lines_intercepted [0:DIVIDE_LATENCY-1][0:PADDLE_COUNT-1][0:12-1];
    always_ff @(posedge clk) begin
        for (int k = 0; k < DIVIDE_LATENCY; k++) begin
            for (int i = 0; i < PADDLE_COUNT; i++) begin
                for (int j = 0; j < 12; j++) begin
                    if (lane == k) begin    // TODO: validate the assumption that the pipelining wraps around to re-align on quotients, and that x1/y1/y2 will evaluate unreplaced
                        if (done[k][i][j] && ~busy[k][i][j] && ((y1[k][i][j] > draw.y) ^ (y2[k][i][j] > draw.y) && (x < quotients[k][i][j] + x1[i][j]))) begin
                            lines_intercepted[k][i][j] <= 1'b1;
                        end else begin
                            lines_intercepted[k][i][j] <= 1'b0;
                        end
                    end
                end
            end
        end
    end

    logic consider_face [0:PADDLE_COUNT-1][0:6-1];
    always_comb begin
        for (int k = 0; k < DIVIDE_LATENCY; k++) begin
            for (int i = 0; i < PADDLE_COUNT; i++) begin
                // written to match the order of paddle_surface_center (front, left, up, right, down, back)
                // TODO: fix this syntax to the new version of normal vectors
                consider_face[i][0] = (paddle_inward_normal_vector[i].z < 0) ? 1'b1 : 1'b0;
                consider_face[i][1] = (paddle_side_normal_vector[i][0].z < 0) ? 1'b1 : 1'b0;
                consider_face[i][2] = (paddle_side_normal_vector[i][1].z < 0) ? 1'b1 : 1'b0;
                consider_face[i][3] = (paddle_side_normal_vector[i][2].z < 0) ? 1'b1 : 1'b0;
                consider_face[i][4] = (paddle_side_normal_vector[i][3].z < 0) ? 1'b1 : 1'b0;
                consider_face[i][5] = (paddle_inward_normal_vector[i].z > 0) ? 1'b1 : 1'b0;
                
                // lines_intercepted handle the pipelining, plot_face will thus be assessed within the scope of the pipeline
                if (consider_face[i][0] && ({1'b0, lines_intercepted[k][i][0]} + {1'b0, lines_intercepted[k][i][1]} + {1'b0, lines_intercepted[k][i][2]} + {1'b0, lines_intercepted[k][i][3]} == 2'd2)) begin
                    plot_face[i][0] = 1'b1;

                    plot_face[i][1:6-1] = '0;
                end else if (consider_face[i][1] && ({1'b0, lines_intercepted[k][i][2]} + {1'b0, lines_intercepted[k][i][6]} + {1'b0, lines_intercepted[k][i][10]} + {1'b0, lines_intercepted[k][i][11]} == 2'd2)) begin
                    plot_face[i][1] = 1'b1;

                    {plot_face[i][0], plot_face[i][2:6-1]} = '0;
                end else if (consider_face[i][2] && ({1'b0, lines_intercepted[k][i][3]} + {1'b0, lines_intercepted[k][i][7]} + {1'b0, lines_intercepted[k][i][8]} + {1'b0, lines_intercepted[k][i][11]} == 2'd2)) begin
                    plot_face[i][2] = 1'b1;

                    {plot_face[i][0:1], plot_face[i][3:6-1]} = '0;
                end else if (consider_face[i][3] && ({1'b0, lines_intercepted[k][i][0]} + {1'b0, lines_intercepted[k][i][4]} + {1'b0, lines_intercepted[k][i][8]} + {1'b0, lines_intercepted[k][i][9]} == 2'd2)) begin
                    plot_face[i][3] = 1'b1;

                    {plot_face[i][0:2], plot_face[4:6-1]} = '0;
                end else if (consider_face[i][4] && ({1'b0, lines_intercepted[k][i][1]} + {1'b0, lines_intercepted[k][i][5]} + {1'b0, lines_intercepted[k][i][9]} + {1'b0, lines_intercepted[k][i][10]} == 2'd2)) begin
                    plot_face[i][4] = 1'b1;

                    {plot_face[i][0:3], plot_face[5]} = '0;
                end else if (consider_face[i][5] && ({1'b0, lines_intercepted[k][i][4]} + {1'b0, lines_intercepted[k][i][5]} + {1'b0, lines_intercepted[k][i][6]} + {1'b0, lines_intercepted[k][i][7]} == 2'd2)) begin
                    plot_face[i][5] = 1'b1;

                    plot_face[i][0:4] = '0;
                end
            end
        end
    end

endmodule