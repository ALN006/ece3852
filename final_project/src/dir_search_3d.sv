module dir_search_3d
    import geometry_pkg::*;
    #(  parameter   angle_t             THETA_LOWER_BOUND   = '0,
        parameter   angle_t             THETA_UPPER_BOUND   = PI,
        parameter   angle_t             PHI_LOWER_BOUND     = '0,
        parameter   angle_t             PHI_UPPER_BOUND     = PI )(
        input       logic               clk,
        input       cart_coord_t        origin,
        input       cart_coord_t        destination,
        input       logic               search_tick,
        output      angle_t             theta,
        output      angle_t             phi
    );
    cart_coord_t    point_offset_origin;
    cart_coord_2d_t point_offset_origin_zx;
    always_comb begin : input_layer
        point_offset_origin = trunc_sub( destination, origin );
        point_offset_origin_xy = '{
                x: point_offset_origin.x,
                y: point_offset_origin.y
            } ;
    end
    cart_coord_2d_t point_offset_origin_xy;
    always_ff @(posedge clk) begin : middle_and_output_layers
        if (search_tick == 1'b1) begin
            point_offset_origin_zx <=  '{
                x: point_offset_origin.z,
                y: cosp(.distance(point_offset_origin.x), .angle(theta_d)) + sinp(.distance(point_offset_origin.y), .angle(theta_d))
            };
            theta <= theta_d;
            phi <= phi_d;
        end
    end
    angle_t theta_d;
    dir_search_2d #(
        .LOWER_BOUND_ANGLE(THETA_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(THETA_UPPER_BOUND)       ) search_theta_d ( // pipeline stage 1
        .clk, .restart(search_tick),
        .target(point_offset_origin_xy),

        .direction(theta_d)
    );
    angle_t phi_d;
    dir_search_2d #(
        .LOWER_BOUND_ANGLE(PHI_LOWER_BOUND),
        .UPPER_BOUND_ANGLE(PHI_UPPER_BOUND)         ) search_phi ( // pipeline stage 2
        .clk, .restart(search_tick),
        .target(point_offset_origin_zx),

        .direction(phi_d)
    );
endmodule
