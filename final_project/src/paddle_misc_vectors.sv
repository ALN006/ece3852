module paddle_misc_vectors
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                            = 2  ) (
        input       polar_coord_t   paddle_top_right            [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    paddle_top_right_in_cart    [ 0 : PADDLE_COUNT - 1 ],   // TODO: this reeks of a multiple sources of truth issue, gotta change that with a submodule
        output      cart_coord_t    paddle_center               [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_theta_dir           [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_phi_dir             [ 0 : PADDLE_COUNT - 1 ],
    );
    cart_coord_t    paddle_top_right_in_cart     [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        paddle_center[i] = polar_to_cart('{ 
                radius: cosp(
                    .angle(PADDLE_HALF_THETA_OFFSET), 
                    .distance(
                        cosp( 
                            .angle(PADDLE_HALF_PHI_OFFSET), 
                            .distance(paddle_top_right[i].radius + PADDLE_HALF_RADIUS_OFFSET)
                        ))),
                theta:  paddle_top_right[i].theta    + PADDLE_HALF_THETA_OFFSET,
                phi:    paddle_top_right[i].phi      + PADDLE_HALF_PHI_OFFSET
            });
        span_in_theta_dir[i]  = trunc_sub(polar_to_cart('{
                    radius: paddle_top_right[i].radius,
                    theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET,
                    phi:    paddle_top_right[i].phi
                }),
            paddle_top_right_in_cart[i]
        );
        span_in_phi_dir[i] = trunc_sub(polar_to_cart('{
                    radius: paddle_top_right[i].radius,
                    theta:  paddle_top_right[i].theta,
                    phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET
                }),
            paddle_top_right_in_cart[i]
        );
    end
endmodule
