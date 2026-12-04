module dir_search_3d
    import geometry_pkg::*;
    #(  parameter   angle_t             THETA_LOWER_BOUND   = '0,
        parameter   angle_t             THETA_UPPER_BOUND   = PI,
        parameter   angle_t             PHI_LOWER_BOUND     = '0,
        parameter   angle_t             PHI_UPPER_BOUND     = PI,
        localparam  int                 THETA_STAGE_LATENCY = $clog2(THETA_UPPER_BOUND - THETA_LOWER_BOUND) + 1,
        localparam  int                 PHI_STAGE_LATENCY   = $clog2(PHI_UPPER_BOUND - PHI_LOWER_BOUND) + 1,
        localparam  int                 PIPELINED_LATENCY   = (THETA_STAGE_LATENCY > PHI_STAGE_LATENCY) ? THETA_STAGE_LATENCY : PHI_STAGE_LATENCY  )(
        input       logic               clk,
        input       cart_coord_t        origin,
        input       cart_coord_t        destination,
        input       logic               restart,
        output      angle_t             theta,
        output      angle_t             phi
    );
    cart_coord_t    point_offset_origin;
    assign point_offset_origin = trunc_sub( destination, origin );

    logic [ PIPELINED_LATENCY - 1 : 0 ] restart_shift_reg;
    cart_coord_2d_t                     point_offset_origin_xy;
    cart_coord_2d_t                     point_offset_origin_zx;
    always_ff @(posedge clk) begin : origin_offset_vectors
        restart_shift_reg <= (restart == 1'b1) ? (1 << (PIPELINED_LATENCY - 1)) : { 1'b0, restart_shift_reg[ PIPELINED_LATENCY - 1 : 1]};
        point_offset_origin_xy <=  (restart == 1'b1) ? '{
            x: point_offset_origin.x,
            y: point_offset_origin.y
        } : point_offset_origin_xy;
        point_offset_origin_zx <= (restart_shift_reg[0] == 1'b1) ? '{
            x: point_offset_origin.z,
            y: cosp(.distance(point_offset_origin.x), .angle(theta_d)) + sinp(.distance(point_offset_origin.y), .angle(theta_d))
        } : point_offset_origin_zx;
        theta <= theta_d;
    end

    angle_t theta_d;
    dir_search_2d #(
        .LOWER_BOUND_ANGLE(THETA_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(THETA_UPPER_BOUND)       ) search_theta_d (
        .clk, .restart,
        .target(point_offset_origin_xy),

        .direction(theta_d)
    );
    dir_search_2d #(
        .LOWER_BOUND_ANGLE(PHI_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(PHI_UPPER_BOUND)         ) search_phi (
        .clk, .restart(restart_shift_reg[0]),
        .target(point_offset_origin_zx),

        .direction(phi)
    );
endmodule
