module paddle_centers
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                    = 2  )(
        input       polar_coord_t   paddle_top_right        [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    paddle_center           [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ] // front, left, up, right, down, back
    );
    dist_t          lr_face_radius      [ 0 : PADDLE_COUNT - 1 ];
    dist_t          ud_face_radius      [ 0 : PADDLE_COUNT - 1 ];
    dist_t          front_face_radius   [ 0 : PADDLE_COUNT - 1 ];
    dist_t          back_face_radius    [ 0 : PADDLE_COUNT - 1 ];
    polar_coord_t   paddle_center_polar [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        lr_face_radius[i] = cosp( 
            .angle(PADDLE_HALF_PHI_OFFSET), 
            .distance(paddle_top_right[i].radius + PADDLE_HALF_RADIUS_OFFSET)
        );
        ud_face_radius[i] = cosp( 
            .angle(PADDLE_HALF_THETA_OFFSET), 
            .distance(paddle_top_right[i].radius + PADDLE_HALF_RADIUS_OFFSET)
        );
        front_face_radius[i] = cosp(
            .angle(PADDLE_HALF_THETA_OFFSET),
            .distance(cosp(
                    .angle(PADDLE_HALF_PHI_OFFSET),
                    .distance(paddle_top_right[i].radius)
                ))
        );
        back_face_radius[i] = cosp(
            .angle(PADDLE_HALF_THETA_OFFSET),
            .distance(cosp(
                    .angle(PADDLE_HALF_PHI_OFFSET),
                    .distance(paddle_top_right[i].radius + PADDLE_RADIUS_OFFSET)
                ))
        );
        paddle_center_polar[i]  = '{ 
            radius: cosp(
                .angle(PADDLE_HALF_THETA_OFFSET), 
                .distance(lr_face_radius[i])
            ),
            theta:  paddle_top_right[i].theta    + PADDLE_HALF_THETA_OFFSET,
            phi:    paddle_top_right[i].phi      + PADDLE_HALF_PHI_OFFSET
        };
        paddle_center[i] = polar_to_cart(paddle_center_polar[i]);
        paddle_surface_center[i][0] = polar_to_cart('{
                radius: front_face_radius[i],
                theta:  paddle_center_polar[i].theta,
                phi:    paddle_center_polar[i].phi
            });
        paddle_surface_center[i][1] = polar_to_cart('{
                radius: lr_face_radius[i],
                theta:  paddle_center_polar[i].theta + PADDLE_HALF_THETA_OFFSET,
                phi:    paddle_center_polar[i].phi
            });
        paddle_surface_center[i][2] = polar_to_cart('{
                radius: ud_face_radius[i],
                theta:  paddle_center_polar[i].theta,
                phi:    paddle_center_polar[i].phi - PADDLE_HALF_PHI_OFFSET
            });
        paddle_surface_center[i][3] = polar_to_cart('{
                radius: lr_face_radius[i],
                theta:  paddle_center_polar[i].theta - PADDLE_HALF_THETA_OFFSET,
                phi:    paddle_center_polar[i].phi
            });
        paddle_surface_center[i][4] = polar_to_cart('{
                radius: ud_face_radius[i],
                theta:  paddle_center_polar[i].theta,
                phi:    paddle_center_polar[i].phi + PADDLE_HALF_PHI_OFFSET
            });
        paddle_surface_center[i][5] = polar_to_cart('{
                radius: back_face_radius[i],
                theta:  paddle_center_polar[i].theta,
                phi:    paddle_center_polar[i].phi
            });
    end
endmodule
