module paddle_span_and_vertices
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                        = 2  ) (
        input       polar_coord_t   paddle_top_right            [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_theta_dir           [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_phi_dir             [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    vertices                    [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ]
    );
    paddle_vertices #(
        .PADDLE_COUNT(PADDLE_COUNT)             ) paddle_vertices_gen (
        .paddle_top_right,

        .vertices
    );
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        span_in_theta_dir[i]  = trunc_sub(polar_to_cart('{
                    radius: paddle_top_right[i].radius,
                    theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET,
                    phi:    paddle_top_right[i].phi
                }),
            vertices[i][0]
        );
        span_in_phi_dir[i] = trunc_sub(polar_to_cart('{
                    radius: paddle_top_right[i].radius,
                    theta:  paddle_top_right[i].theta,
                    phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET
                }),
            vertices[i][0]
        );
    end
endmodule
