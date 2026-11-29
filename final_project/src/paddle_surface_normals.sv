module paddle_surface_normals 
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                            = 2  ) (
        input       polar_coord_t   paddles         [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    inward_normals  [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    side_normals    [ 0 : PADDLE_COUNT - 1 ][ 0 : 4 - 1 ] // radially left, up, right, down
    );
    angle_t right_theta     [ 0 : PADDLE_COUNT - 1 ];
    angle_t center_theta    [ 0 : PADDLE_COUNT - 1 ];
    angle_t left_theta      [ 0 : PADDLE_COUNT - 1 ];
    angle_t up_phi          [ 0 : PADDLE_COUNT - 1 ];
    angle_t center_phi      [ 0 : PADDLE_COUNT - 1 ];
    angle_t down_phi        [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        right_theta[i]      = paddles[i].theta;
        center_theta[i]     = paddles[i].theta  + PADDLE_HALF_THETA_OFFSET;
        left_theta[i]       = paddles[i].theta  + PADDLE_THETA_OFFSET;
        up_phi[i]           = paddles[i].phi;
        center_phi[i]       = paddles[i].phi    + PADDLE_HALF_PHI_OFFSET;
        down_phi[i]         = center_phi[i]     + PADDLE_PHI_OFFSET;
        inward_normals[i]   = polar_to_cart('{
                radius: dist_t'(1 << (UNIT_SHIFT + 1)) | dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    center_phi[i]
            });
        side_normals[i][0]  = polar_to_cart('{
                radius: 1 << UNIT_SHIFT,
                theta:  left_theta[i] + HALF_PI,
                phi:    center_phi[i]
            });
        side_normals[i][1]  = polar_to_cart('{
                radius: 1 << UNIT_SHIFT,
                theta:  center_theta[i],
                phi:    up_phi[i] - HALF_PI
            });
        side_normals[i][2]  = polar_to_cart('{
                radius: 1 << UNIT_SHIFT,
                theta:  right_theta[i] - HALF_PI,
                phi:    center_phi[i]
            });
        side_normals[i][3]  = polar_to_cart('{
                radius: 1 << UNIT_SHIFT,
                theta:  center_theta[i],
                phi:    down_phi[i] + HALF_PI
            });
    end
endmodule
