/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDSIGNAL */
 
// -----------------------------------------------------------------------------
// paddle_plot_face : which face (if any) of each paddle covers the pixel being drawn
//
// Method (same even-odd / XOR-of-edge-crossings convention as before):
//   a face covers a pixel iff the pixel is front-facing AND a ray cast from the pixel
//   in +x crosses an ODD number of that face's 4 projected edges.
//
// Per frame (once, in vertical blanking, at draw == (0, SETUP_LINE)):
//   * for each of the 12 edges per paddle, convert its endpoints from the eye-relative
//     screen frame of screen_vertices into the raster frame of `draw`
//         raster = screen_vertex + eye_xy - TOP_LEFT.xy          (same as the ball path)
//     and compute dx/dy ONCE (shared divider per paddle, SLOPE_FRAC_BITS fractional bits)
//   * pre-load the x-crossing of every edge at scanline 0 (acc = x1 - slope*y1)
//   * decide which of the 6 faces are front-facing (see "Backface culling" below)
// Per line (at draw.x == ACTIVE.x, lines 0 .. ACTIVE.y-2):
//   * acc += slope, so acc always holds the edge's x-crossing for the NEXT line to draw.
//     No division happens while pixels are being drawn.
// Per pixel:
//   * look LATENCY pixels ahead (forward_index_2d, like the ball path) so that plot_face
//     lines up with `draw` after the pipeline registers.
//
// Timing contract with the rest of the pipeline (LATENCY = 2):
//   1 cycle : lines_intercepted register in this module
//   1 cycle : `valid` / light_dir / normal_dir registers in paddle_surface_brightness
//   If either of those changes, change LATENCY to match.
//   Needs screen_vertices to be settled before SETUP_LINE (paddle_screen_vertices
//   finishes roughly one scanline after frame_tick) and eye_xy to be the same eye
//   that paddle_screen_vertices used.
//
// Backface culling:
//   Face loops below are ordered outward-counter-clockwise for the 3D box when
//   sin(phi) > 0. The (r, theta, phi) -> xyz map has Jacobian r^2 * sin(phi), so the loop
//   orientation flips when sin(phi) < 0 and is independent of the sign of radius. The sign
//   of sin(phi) is read from paddle_normals[i][0].phi (= top_right.phi + HALF_PHI_OFFSET).
//   Facing is then the sign of the projected quad's signed area (diagonal cross product).
//   Degenerate (zero area) faces are never plotted.
//   INVERT_WINDING is an escape hatch in case the projection convention is ever changed.
//
// Other face/edge conventions (unchanged):
//   vertices : 0..3 front loop (top right, bottom right, bottom left, top left), 4..7 back loop
//   edges    : 0-3 front loop, 4-7 back loop, 8-11 = 0-4, 1-5, 2-6, 3-7
//   faces    : front, left, up, right, down, back
// -----------------------------------------------------------------------------
module paddle_plot_face
    import geometry_pkg::*;
    #(  parameter   int                                         PADDLE_COUNT    = 2,
        parameter   cart_coord_2d_t                             MAX_DRAW        = '{x: dist_t'(1024), y: dist_t'(1024)},
        parameter   cart_coord_2d_t                             ACTIVE          = '{x: dist_t'(640),  y: dist_t'(480)},
        parameter   int                                         LATENCY         = 2,
        parameter   int                                         SETUP_LINE      = 490,
        parameter   int                                         SLOPE_FRAC_BITS = 8,
        parameter   bit                                         INVERT_WINDING  = 1'b0  )(
        input       logic                                       clk,
        input       logic                                       frame_tick,
        input       cart_coord_2d_t                             screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t                             draw,
        input       cart_coord_2d_t                             eye_xy,
        input       polar_coord_t                               paddle_normals  [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ],
        output      logic [ PADDLE_COUNT - 1 : 0 ][ 6 - 1 : 0 ] plot_face
    );
    localparam int CW   = DIST_WIDTH + 2;       // headroom for eye offset / differences
    localparam int AW   = 2 * DIST_WIDTH;       // slope / crossing accumulator + divider width
    localparam int FRAC = SLOPE_FRAC_BITS;
    typedef logic signed [ CW - 1 : 0 ] coord_t;
    typedef logic signed [ AW - 1 : 0 ] acc_t;
 
    generate
        if (FRAC > AW - CW) begin : check_frac
            $error("SLOPE_FRAC_BITS too large: dx << FRAC must fit in 2*DIST_WIDTH bits");
        end
        if (SETUP_LINE < int'(ACTIVE.y) || SETUP_LINE > int'(MAX_DRAW.y)) begin : check_setup_line
            $error("SETUP_LINE must be inside vertical blanking");
        end
    endgenerate
 
    // vertex pairs of the 12 edges, and the 4 edges / 4 loop vertices of each face
    localparam int EDGE_A    [ 0 : 11 ]          = '{ 0, 1, 2, 3, 4, 5, 6, 7, 0, 1, 2, 3 };
    localparam int EDGE_B    [ 0 : 11 ]          = '{ 1, 2, 3, 0, 5, 6, 7, 4, 4, 5, 6, 7 };
    localparam int FACE_EDGE [ 0 : 5 ][ 0 : 3 ]  = '{ '{ 0, 1,  2,  3 },    // front
                                                      '{ 2, 6, 10, 11 },    // left
                                                      '{ 3, 7,  8, 11 },    // up
                                                      '{ 0, 4,  8,  9 },    // right
                                                      '{ 1, 5,  9, 10 },    // down
                                                      '{ 4, 5,  6,  7 } };  // back
    localparam int FACE_LOOP [ 0 : 5 ][ 0 : 3 ] = '{ '{ 0, 3, 2, 1 },       // front
                                                     '{ 2, 3, 7, 6 },       // left
                                                     '{ 0, 4, 7, 3 },       // up
                                                     '{ 0, 1, 5, 4 },       // right
                                                     '{ 1, 2, 6, 5 },       // down
                                                     '{ 4, 5, 6, 7 } };     // back
 
    // =========================================================================
    // per-frame setup
    // =========================================================================
    typedef enum logic [ 2 : 0 ] { S_IDLE, S_EDGE_REQ, S_EDGE_WAIT, S_EDGE_MUL, S_EDGE_STORE, S_FACE_MUL, S_FACE_STORE } state_t;
 
    state_t state       [ 0 : PADDLE_COUNT - 1 ];
    logic [ 3 : 0 ] edge_idx [ 0 : PADDLE_COUNT - 1 ];
    logic [ 2 : 0 ] face_idx [ 0 : PADDLE_COUNT - 1 ];
 
    // results used while drawing
    acc_t   acc     [ 0 : PADDLE_COUNT - 1 ][ 0 : 11 ];     // fixed point x-crossing, for the line being / about to be drawn
    acc_t   step    [ 0 : PADDLE_COUNT - 1 ][ 0 : 11 ];     // fixed point dx per line
    coord_t y1s     [ 0 : PADDLE_COUNT - 1 ][ 0 : 11 ];
    coord_t y2s     [ 0 : PADDLE_COUNT - 1 ][ 0 : 11 ];
    logic   facing  [ 0 : PADDLE_COUNT - 1 ][ 0 : 5 ];
 
    // current edge endpoints, in the raster frame of `draw`
    coord_t ea_x [ 0 : PADDLE_COUNT - 1 ];
    coord_t ea_y [ 0 : PADDLE_COUNT - 1 ];
    coord_t eb_x [ 0 : PADDLE_COUNT - 1 ];
    coord_t eb_y [ 0 : PADDLE_COUNT - 1 ];
    // current face diagonals (differences, so the eye-relative frame is fine)
    coord_t d1_x [ 0 : PADDLE_COUNT - 1 ];
    coord_t d1_y [ 0 : PADDLE_COUNT - 1 ];
    coord_t d2_x [ 0 : PADDLE_COUNT - 1 ];
    coord_t d2_y [ 0 : PADDLE_COUNT - 1 ];
    logic   loop_is_outward [ 0 : PADDLE_COUNT - 1 ];       // sin(phi) >= 0
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            ea_x[i] = coord_t'(screen_vertices[i][EDGE_A[edge_idx[i]]].x) + coord_t'(eye_xy.x) - coord_t'(TOP_LEFT.x);
            ea_y[i] = coord_t'(screen_vertices[i][EDGE_A[edge_idx[i]]].y) + coord_t'(eye_xy.y) - coord_t'(TOP_LEFT.y);
            eb_x[i] = coord_t'(screen_vertices[i][EDGE_B[edge_idx[i]]].x) + coord_t'(eye_xy.x) - coord_t'(TOP_LEFT.x);
            eb_y[i] = coord_t'(screen_vertices[i][EDGE_B[edge_idx[i]]].y) + coord_t'(eye_xy.y) - coord_t'(TOP_LEFT.y);
            d1_x[i] = coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][2]].x) - coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][0]].x);
            d1_y[i] = coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][2]].y) - coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][0]].y);
            d2_x[i] = coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][3]].x) - coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][1]].x);
            d2_y[i] = coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][3]].y) - coord_t'(screen_vertices[i][FACE_LOOP[face_idx[i]][1]].y);
            loop_is_outward[i] = (sin(paddle_normals[i][0].phi) >= dist_t'(0));
        end
    end
 
    // one divider per paddle, used only during setup
    /* verilator lint_off PROCASSINIT */
    logic [ 3 : 0 ] por_sr = '0;                            // power-up reset for the dividers (FPGA initial value)
    always_ff @(posedge clk) por_sr <= { por_sr[2:0], 1'b1 };
    /* verilator lint_on PROCASSINIT */
 
    acc_t           div_a       [ 0 : PADDLE_COUNT - 1 ];
    acc_t           div_b       [ 0 : PADDLE_COUNT - 1 ];
    logic           div_req     [ 0 : PADDLE_COUNT - 1 ];
    logic           div_done    [ 0 : PADDLE_COUNT - 1 ];
    logic [ AW - 1 : 0 ] div_quot [ 0 : PADDLE_COUNT - 1 ];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin : face_divide_by_paddle
            divider #(
                .INPUT_WIDTH(AW)
            )  edge_slope_division  (
                .clk,
                .rst_n(por_sr[3]),
                .req(div_req[i]),
                .is_signed(1'b1),
                .dividend(div_a[i]),
                .divisor(div_b[i]),
 
                .busy(),
                .done(div_done[i]),
                .div_by_zero(),
                .quotient(div_quot[i]),
                .remainder()
            );
        end
    endgenerate
 
    logic setup_start;
    assign setup_start = (draw.x == dist_t'(0)) && (draw.y == dist_t'(SETUP_LINE));
 
    coord_t                         x1_q    [ 0 : PADDLE_COUNT - 1 ];
    coord_t                         y1_q    [ 0 : PADDLE_COUNT - 1 ];
    coord_t                         y2_q    [ 0 : PADDLE_COUNT - 1 ];
    acc_t                           slope_q [ 0 : PADDLE_COUNT - 1 ];
    logic signed [ AW + CW - 1 : 0 ] prod_q [ 0 : PADDLE_COUNT - 1 ];
    logic signed [ 2*CW - 1    : 0 ] cross_a [ 0 : PADDLE_COUNT - 1 ];
    logic signed [ 2*CW - 1    : 0 ] cross_b [ 0 : PADDLE_COUNT - 1 ];
 
    always_ff @(posedge clk) begin : setup_and_line_advance
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            div_req[i] <= 1'b0;
 
            // advance every edge to the crossing for the next line (visible lines only)
            if (draw.x == ACTIVE.x && draw.y < ACTIVE.y - dist_t'(1)) begin
                for (int e = 0; e < 12; e++) acc[i][e] <= acc[i][e] + step[i][e];
            end
 
            if (frame_tick) begin
                state[i]    <= S_IDLE;
                edge_idx[i] <= '0;
                face_idx[i] <= '0;
            end else begin
                case (state[i])
                    S_IDLE: begin
                        if (setup_start) begin
                            edge_idx[i] <= '0;
                            face_idx[i] <= '0;
                            state[i]    <= S_EDGE_REQ;
                        end
                    end
                    S_EDGE_REQ: begin
                        x1_q[i] <= ea_x[i];
                        y1_q[i] <= ea_y[i];
                        y2_q[i] <= eb_y[i];
                        if (eb_y[i] == ea_y[i]) begin               // horizontal edge: never crosses a scanline
                            slope_q[i]  <= '0;
                            state[i]    <= S_EDGE_MUL;
                        end else begin
                            div_a[i]    <= (acc_t'(eb_x[i]) - acc_t'(ea_x[i])) <<< FRAC;
                            div_b[i]    <= acc_t'(eb_y[i]) - acc_t'(ea_y[i]);
                            div_req[i]  <= 1'b1;
                            state[i]    <= S_EDGE_WAIT;
                        end
                    end
                    S_EDGE_WAIT: begin
                        if (div_done[i]) begin
                            slope_q[i]  <= acc_t'(div_quot[i]);
                            state[i]    <= S_EDGE_MUL;
                        end
                    end
                    S_EDGE_MUL: begin
                        prod_q[i]   <= slope_q[i] * y1_q[i];        // slope * y1, to back-extrapolate to line 0
                        state[i]    <= S_EDGE_STORE;
                    end
                    S_EDGE_STORE: begin
                        acc[i][edge_idx[i]]  <= (acc_t'(x1_q[i]) <<< FRAC) - acc_t'(prod_q[i]);
                        step[i][edge_idx[i]] <= slope_q[i];
                        y1s[i][edge_idx[i]]  <= y1_q[i];
                        y2s[i][edge_idx[i]]  <= y2_q[i];
                        if (edge_idx[i] == 4'd11) begin
                            face_idx[i] <= '0;
                            state[i]    <= S_FACE_MUL;
                        end else begin
                            edge_idx[i] <= edge_idx[i] + 4'd1;
                            state[i]    <= S_EDGE_REQ;
                        end
                    end
                    S_FACE_MUL: begin
                        cross_a[i]  <= d1_x[i] * d2_y[i];
                        cross_b[i]  <= d1_y[i] * d2_x[i];
                        state[i]    <= S_FACE_STORE;
                    end
                    S_FACE_STORE: begin
                        facing[i][face_idx[i]] <= (cross_a[i] != cross_b[i])
                            && ((cross_a[i] > cross_b[i]) ^ loop_is_outward[i] ^ INVERT_WINDING);
                        if (face_idx[i] == 3'd5) begin
                            state[i]    <= S_IDLE;
                        end else begin
                            face_idx[i] <= face_idx[i] + 3'd1;
                            state[i]    <= S_FACE_MUL;
                        end
                    end
                    default: state[i] <= S_IDLE;
                endcase
            end
        end
    end
 
    // =========================================================================
    // per-pixel
    // =========================================================================
    cart_coord_2d_t fwd;                                    // the pixel LATENCY cycles from now
    forward_index_2d #(
        .INDEX_1D(dist_t),
        .LOOKAHEAD(LATENCY),
        .BOUND1(MAX_DRAW.x + dist_t'(1)),
        .BOUND2(MAX_DRAW.y + dist_t'(1))
    )   future_draw_coords  (
        .x(draw.x), .y(draw.y),
 
        .fwd_x(fwd.x), .fwd_y(fwd.y)
    );
 
    logic   fwd_visible;
    coord_t fwd_y_c;
    acc_t   fwd_x_fixed;
    assign fwd_visible  = (fwd.x < ACTIVE.x) && (fwd.y < ACTIVE.y);
    assign fwd_y_c      = coord_t'(fwd.y);
    assign fwd_x_fixed  = acc_t'(fwd.x) <<< FRAC;
 
    // a pixel is left of an edge's crossing iff the +x ray from it hits that edge
    logic lines_intercepted [ 0 : PADDLE_COUNT - 1 ][ 0 : 12 - 1 ];
    always_ff @(posedge clk) begin : edge_crossings
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int e = 0; e < 12; e++) begin
                lines_intercepted[i][e] <= fwd_visible
                    && ((y1s[i][e] > fwd_y_c) ^ (y2s[i][e] > fwd_y_c))
                    && (fwd_x_fixed < acc[i][e]);
            end
        end
    end
 
    // lines_intercepted handle the pipelining, plot_face is thus assessed within the scope of the pipeline.
    // Front-facing faces of a convex solid cannot overlap, so at most one is true; the chain makes it one-hot regardless.
    logic face_hit [ 0 : PADDLE_COUNT - 1 ][ 0 : 5 ];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            plot_face[i] = '0;
            for (int f = 5; f >= 0; f--) begin
                face_hit[i][f] = facing[i][f] && (   lines_intercepted[i][FACE_EDGE[f][0]]
                                                   ^ lines_intercepted[i][FACE_EDGE[f][1]]
                                                   ^ lines_intercepted[i][FACE_EDGE[f][2]]
                                                   ^ lines_intercepted[i][FACE_EDGE[f][3]] );
                if (face_hit[i][f]) begin
                    plot_face[i]    = '0;
                    plot_face[i][f] = 1'b1;
                end
            end
        end
    end
endmodule
 
/* verilator lint_on UNUSEDSIGNAL */
/* verilator lint_on PINCONNECTEMPTY */
