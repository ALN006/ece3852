module paddle_surface_normals 
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                            = 2  ) (
        input       polar_coord_t   paddles         [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    inward_normals  [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    side_normals    [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ] // radially left, up, right, down
    );
    angle_t         center_theta                [ 0 : PADDLE_COUNT - 1 ];
    angle_t         center_theta_incr_offset    [ 0 : PADDLE_COUNT - 1 ];
    angle_t         center_theta_decr_offset    [ 0 : PADDLE_COUNT - 1 ];
    angle_t         center_phi                  [ 0 : PADDLE_COUNT - 1 ];
    angle_t         center_phi_incr_offset      [ 0 : PADDLE_COUNT - 1 ];
    angle_t         center_phi_decr_offset      [ 0 : PADDLE_COUNT - 1 ];
    polar_coord_t   paddle_radial_center        [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    paddle_radial_center_cart   [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        center_theta[i]             = paddles[i].theta  + PADDLE_HALF_THETA_OFFSET;
        center_theta_incr_offset[i] = center_theta[i]   + PADDLE_THETA_OFFSET;
        center_theta_decr_offset[i] = center_theta[i]   - PADDLE_THETA_OFFSET;
        center_phi[i]               = paddles[i].phi    + PADDLE_HALF_PHI_OFFSET;
        center_phi_incr_offset[i]   = center_phi[i]     + PADDLE_PHI_OFFSET;
        center_phi_decr_offset[i]   = center_phi[i]     - PADDLE_PHI_OFFSET;
        inward_normals[i] = polar_to_cart('{
                radius: dist_t'(1 << (UNIT_SHIFT + 1)) | dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    center_phi[i]
            });
        paddle_radial_center[i] = '{
            radius: paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET,
            theta:  center_theta[i],
            phi:    center_phi[i]
        };
        paddle_radial_center_cart[i] = polar_to_cart(paddle_radial_center[i]);
        side_normals[i][0] = trunc_sub(
            polar_to_cart('{
                    radius: paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET,
                    theta:  center_theta_incr_offset[i],
                    phi:    center_phi[i]
                }),
            paddle_radial_center_cart[i]
        );
        side_normals[i][1] = trunc_sub(
            polar_to_cart('{
                    radius: paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET,
                    theta:  center_theta[i],
                    phi:    center_phi_decr_offset[i]
                }),
            paddle_radial_center_cart[i]
        );
        side_normals[i][2] = trunc_sub(
            polar_to_cart('{
                    radius: paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET,
                    theta:  center_theta_decr_offset[i],
                    phi:    center_phi[i]
                }),
            paddle_radial_center_cart[i]
        );
        side_normals[i][3] = trunc_sub(
            polar_to_cart('{
                    radius: paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET,
                    theta:  center_theta[i],
                    phi:    center_phi_incr_offset[i]
                }),
            paddle_radial_center_cart[i]
        );
    end
endmodule
