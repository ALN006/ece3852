module dir_search_3d
    import geometry_pkg::*;
    #(  parameter   angle_t             THETA_LOWER_BOUND   = '0,
        parameter   angle_t             THETA_UPPER_BOUND   = PI,
        parameter   angle_t             PHI_LOWER_BOUND     = '0,
        parameter   angle_t             PHI_UPPER_BOUND     = PI,
        localparam  int                 THETA_STAGE_LATENCY = $clog2(THETA_UPPER_BOUND - THETA_LOWER_BOUND),
        localparam  int                 PHI_STAGE_LATENCY   = $clog2(PHI_UPPER_BOUND - PHI_LOWER_BOUND),
        localparam  int                 PIPELINED_LATENCY   = (THETA_STAGE_LATENCY > PHI_STAGE_LATENCY) ? THETA_STAGE_LATENCY : PHI_STAGE_LATENCY  )(
        input       logic               clk,
        input       cart_coord_t        origin,
        input       cart_coord_t        destination,
        input       logic               restart,
        output      angle_t             theta,
        output      angle_t             phi
    );
    cart_coord_t    point_offset_origin;
    cart_coord_2d_t point_offset_origin_xy;
    cart_coord_2d_t point_offset_origin_zx;
    always_comb begin : origin_offset_vectors
        point_offset_origin    = trunc_sub( destination, origin );
        point_offset_origin_xy = '{
            x: point_offset_origin.x,
            y: point_offset_origin.y
        };
        point_offset_origin_zx = '{
            x: point_offset_origin.z,
            y: cosp(.distance(point_offset_origin.x), .angle(theta)) + sinp(.distance(point_offset_origin.y), .angle(theta))
        };
    end
    logic [ PIPELINED_LATENCY - 1 : 0 ] restart_shift_reg;
    always_ff @( posedge clk ) restart_shift_reg <= (restart == 1'b1) ? (1 << (PIPELINED_LATENCY - 1)) : { 1'b0, restart_shift_reg[ PIPELINED_LATENCY - 1 : 1]};

    dir_search_2d #(
        .LOWER_BOUND_ANGLE(THETA_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(THETA_UPPER_BOUND)       ) search_theta (
        .clk, .restart,
        .target(point_offset_origin_xy),

        .direction(theta)
    );
    dir_search_2d #(
        .LOWER_BOUND_ANGLE(PHI_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(PHI_UPPER_BOUND)         ) search_phi (
        .clk, .restart(restart_shift_reg[0]),
        .target(point_offset_origin_zx),

        .direction(phi)
    );
endmodule
