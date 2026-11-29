// TODO: HIGH PRIORITY: check if this module meets timing, but like does it even matter if this "meets timing" i.e. all paths have 1 cycle latency or less
// TODO: HIGH PRIORITY: check if this module works correctly
// TODO: LOW PRIORITY: consider work efficiency of this module
module ball_paddle_offset_projections
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                    = 2 )(   
        input       polar_coord_t   paddles                             [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    inward_normal_vector                [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    ball_center,
        output      dot_t           in_theta_dir                        [ 0 : PADDLE_COUNT - 1 ],
        output      dot_t           upper_bound_in_theta_dir            [ 0 : PADDLE_COUNT - 1 ],
        output      dot_t           in_phi_dir                          [ 0 : PADDLE_COUNT - 1 ],
        output      dot_t           upper_bound_in_phi_dir              [ 0 : PADDLE_COUNT - 1 ],
        output      dist_t          ball_distance_from_paddle_center    [ 0 : PADDLE_COUNT - 1 ]
    );
    cart_coord_t    paddles_in_cart     [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    theta_offset_vector [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    phi_offset_vector   [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    ball_offset_vector  [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        paddles_in_cart[i]      = polar_to_cart(paddles[i]);
        theta_offset_vector[i]  = trunc_sub(polar_to_cart('{
                    radius: paddles[i].radius,
                    theta:  paddles[i].theta + PADDLE_THETA_OFFSET,
                    phi:    paddles[i].phi
                }),
            paddles_in_cart[i]
        );
        phi_offset_vector[i] = trunc_sub(polar_to_cart('{
                    radius: paddles[i].radius,
                    theta:  paddles[i].theta,
                    phi:    paddles[i].phi + PADDLE_PHI_OFFSET
                }),
            paddles_in_cart[i]
        );
        ball_distance_from_paddle_center[i] = dist_t'(
            dot(
                trunc_sub(
                    ball_center,
                    polar_to_cart('{    // TODO : consider making this an output or having it come in as an input, relocating this and the phi/theta offset vectors may be a good call
                            radius: cosp(
                                .angle(PADDLE_HALF_THETA_OFFSET), 
                                .distance(cosp( 
                                        .angle(PADDLE_HALF_PHI_OFFSET), 
                                        .distance(paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET)
                                    ))
                                ),
                            theta:  paddles[i].theta    + PADDLE_HALF_THETA_OFFSET,
                            phi:    paddles[i].phi      + PADDLE_HALF_PHI_OFFSET
                        })),
                inward_normal_vector[i]
            ) >>> UNIT_SHIFT
        );
        ball_offset_vector[i]       = trunc_sub(ball_center,        paddles_in_cart[i]);
        in_theta_dir[i]             = dot(theta_offset_vector[i],   ball_offset_vector[i]);
        upper_bound_in_theta_dir[i] = dot(theta_offset_vector[i],   theta_offset_vector[i]);
        in_phi_dir[i]               = dot(phi_offset_vector[i],     ball_offset_vector[i]);
        upper_bound_in_phi_dir[i]   = dot(phi_offset_vector[i],     phi_offset_vector[i]);
    end
endmodule
