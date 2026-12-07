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
    localparam int EXTRA_PIPELINE_STAGES = 0;
    localparam int LANE_SEL_VAR_WIDTH = (SEARCH_LATENCY > 1) ? $clog2(SEARCH_LATENCY) : 1; 
    localparam int LOOKAHEAD = DIVIDE_LATENCY + EXTRA_PIPELINE_STAGES;

    logic [ LANE_SEL_VAR_WIDTH - 1 : 0 ] lane;
    always_ff @( posedge pix_clk ) lane <= (lane < LANE_SEL_VAR_WIDTH'(SEARCH_LATENCY - 1)) ? lane + 1 : '0;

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

    dist_t x1 [0:PADDLE_COUNT-1][0:12-1];
    dist_t y1 [0:PADDLE_COUNT-1][0:12-1];
    dist_t y2 [0:PADDLE_COUNT-1][0:12-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin // test 0-1, 1-2, 2-3, 3-0, 4-5, 5-6, 6-7, 7-4, 0-4, 1-5, 2-6, 3-7
            for (int j = 0; j < 8; j++) begin // I don't love my notation here, but it's still slightly more compact than straight up defining each of the 12 case individually
                if (j != 3 && j != 7) begin 
                    // define vertex connections of inner rectangle
                    dividends[i][j] = (screen_vertices[i][j+1].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j] = screen_vertices[i][j+1].y - screen_vertices[i][j].y;
                    
                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j+1].y;

                    // define connections between inner and outer rectangle vertices
                    dividends[i][j+8] = (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j+8] = screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                    x1[i][j+8] = screen_vertices[i][j].x;
                    y1[i][j+8] = screen_vertices[i][j].y;
                    y2[i][j+8] = screen_vertices[i][j+4].y;
                end else begin
                    // define special case vertex connection of outer rectangle
                    dividends[i][j] = (screen_vertices[i][j-3].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j] = screen_vertices[i][j-3].y - screen_vertices[i][j].y;

                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j-3].y;

                    // define connections between inner and outer rectangle vertices
                    dividends[i][j+8] = (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j+8] = screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j-3].y;
                end
            end
        end
    end

    logic [PADDLE_COUNT-1:0][12-1:0] busy;
    logic [PADDLE_COUNT-1:0][12-1:0] individual_done;
    logic done;
    assign done = ((individual_done == '1) && (busy == '0)); // check if every division is done
    logic [DIST_WIDTH-1:0] quotients [0:PADDLE_COUNT-1][0:12-1];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin
            for (genvar j = 0; j < 12; j++) begin
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH*2)
                )(
                    .clk,
                    .rst_n(1'b1), // TODO: consider passing a real signal
                    .req(frame_tick), // TODO: pipeline this to run every pixel, NOT every frame
                    .is_signed(1'b1),
                    .dividend(dividends[i][j]),
                    .divisor(divisors[i][j]),

                    .busy(busy[i][j]),
                    .done(individual_done[i][j]),
                    .div_by_zero(),
                    .quotient(quotients[i][j]),
                    .remainder()
                );
            end
        end
    endgenerate

    logic lines_intercepted [0:PADDLE_COUNT-1][0:12-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 12; j++) begin
                if (done[i][j] && ~busy[i][j] && ((y1[i][j] > draw.y) ^ (y2[i][j] > draw.y) && (x < quotients[i][j] + x1[i][j]))) begin
                    lines_intercepted[i][j] = 1'b1;
                end else begin
                    lines_intercepted[i][j] = 1'b0;
                end
            end
        end
    end

    logic consider_face [0:PADDLE_COUNT-1][0:6-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
                // written to match the order of paddle_surface_center (front, left, up, right, down, back)
            consider_face[i][0] = (paddle_inward_normal_vector[i].z < 0) ? 1'b1 : 1'b0;
            consider_face[i][1] = (paddle_side_normal_vector[i][0].z < 0) ? 1'b1 : 1'b0;
            consider_face[i][2] = (paddle_side_normal_vector[i][1].z < 0) ? 1'b1 : 1'b0;
            consider_face[i][3] = (paddle_side_normal_vector[i][2].z < 0) ? 1'b1 : 1'b0;
            consider_face[i][4] = (paddle_side_normal_vector[i][3].z < 0) ? 1'b1 : 1'b0;
            consider_face[i][5] = (paddle_inward_normal_vector[i].z > 0) ? 1'b1 : 1'b0;
            
            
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

                {plot_face[i][0:2], plot_face[4:6-1]} = '0;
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