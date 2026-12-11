module paddle_surface_normals // TODO: testing
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                = 2  )(
        // input       logic           clk, 
        input       polar_coord_t   paddle_top_right    [ 0 : PADDLE_COUNT - 1 ],
        output      polar_coord_t   paddle_normals             [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ] // radially front, left, up, right, down, back
    );
    angle_t right_theta     [ 0 : PADDLE_COUNT - 1 ];
    angle_t center_theta    [ 0 : PADDLE_COUNT - 1 ];
    angle_t left_theta      [ 0 : PADDLE_COUNT - 1 ];
    angle_t up_phi          [ 0 : PADDLE_COUNT - 1 ];
    angle_t center_phi      [ 0 : PADDLE_COUNT - 1 ];
    angle_t down_phi        [ 0 : PADDLE_COUNT - 1 ];
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
        right_theta[i]      = paddle_top_right[i].theta;
        center_theta[i]     = paddle_top_right[i].theta  + PADDLE_HALF_THETA_OFFSET;
        left_theta[i]       = paddle_top_right[i].theta  + PADDLE_THETA_OFFSET;
        up_phi[i]           = paddle_top_right[i].phi;
        center_phi[i]       = paddle_top_right[i].phi    + PADDLE_HALF_PHI_OFFSET;
        down_phi[i]         = paddle_top_right[i].phi    + PADDLE_PHI_OFFSET;
        paddle_normals[i][0]   = '{
                radius: -dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    center_phi[i]
            };
        paddle_normals[i][1]  = '{
                radius: dist_t'(1 << UNIT_SHIFT),
                theta:  left_theta[i] + HALF_PI,
                phi:    HALF_PI                         // this is increadibly fascinating and hard to explain in words or a diagram
            };
        paddle_normals[i][2]  = '{
                radius: dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    up_phi[i] - HALF_PI
            };
        paddle_normals[i][3]  = '{
                radius: dist_t'(1 << UNIT_SHIFT),
                theta:  right_theta[i] - HALF_PI,
                phi:    HALF_PI                         // this is increadibly fascinating and hard to explain in words or a diagram
            };
        paddle_normals[i][4]  = '{
                radius: dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    down_phi[i] + HALF_PI
            };
        paddle_normals[i][5]   = '{
                radius: dist_t'(1 << UNIT_SHIFT),
                theta:  center_theta[i],
                phi:    center_phi[i]
            };
    end
endmodule
