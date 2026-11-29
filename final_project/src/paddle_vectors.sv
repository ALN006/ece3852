module paddle_vectors
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                            = 2  ) (
        input       polar_coord_t   paddles             [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    paddle_center       [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_theta_dir   [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_phi_dir     [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    inward_normals      [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    side_normals        [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ] // radially left, up, right, down
    );
    paddle_surface_normals #(
        .PADDLE_COUNT(PADDLE_COUNT)
    ) normal_vector_gen (
        .paddles,
        
        .inward_normals,
        .side_normals
    );
    cart_coord_t    paddles_in_cart     [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        paddle_center[i] = polar_to_cart('{ 
                radius: cosp(
                    .angle(PADDLE_HALF_THETA_OFFSET), 
                    .distance(
                        cosp( 
                            .angle(PADDLE_HALF_PHI_OFFSET), 
                            .distance(paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET)
                        ))),
                theta:  paddles[i].theta    + PADDLE_HALF_THETA_OFFSET,
                phi:    paddles[i].phi      + PADDLE_HALF_PHI_OFFSET
            });
        paddles_in_cart[i]    = polar_to_cart(paddles[i]);  // TODO: CONSIDER: making this an input 
        span_in_theta_dir[i]  = trunc_sub(polar_to_cart('{
                    radius: paddles[i].radius,
                    theta:  paddles[i].theta + PADDLE_THETA_OFFSET,
                    phi:    paddles[i].phi
                }),
            paddles_in_cart[i]
        );
        span_in_phi_dir[i] = trunc_sub(polar_to_cart('{
                    radius: paddles[i].radius,
                    theta:  paddles[i].theta,
                    phi:    paddles[i].phi + PADDLE_PHI_OFFSET
                }),
            paddles_in_cart[i]
        );
    end
endmodule
