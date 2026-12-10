module paddle_span_and_vertices
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                        = 2  ) (
        input       polar_coord_t   paddle_top_right            [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    paddle_top_right_cart       [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_theta_dir           [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_phi_dir             [ 0 : PADDLE_COUNT - 1 ],
        output      polar_coord_t   vertices                    [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ]
    );
    always_comb for (int i = 0; i < PADDLE_COUNT; i++) begin
            paddle_top_right_cart[i] = polar_to_cart(paddle_top_right[i]);
            vertices[i][0] = paddle_top_right[i];
            vertices[i][1] = '{
                radius: paddle_top_right[i].radius, 
                phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET, 
                theta:  paddle_top_right[i].theta
            };
            vertices[i][2] = '{
                radius: paddle_top_right[i].radius, 
                phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET, 
                theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET
            };
            vertices[i][3] = '{
                radius: paddle_top_right[i].radius, 
                phi:    paddle_top_right[i].phi, 
                theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET
            };
            vertices[i][4] = '{
                radius: paddle_top_right[i].radius + PADDLE_RADIUS_OFFSET,
                phi:    paddle_top_right[i].phi,
                theta:  paddle_top_right[i].theta
            };
            vertices[i][5] = '{
                radius: paddle_top_right[i].radius + PADDLE_RADIUS_OFFSET, 
                phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET, 
                theta:  paddle_top_right[i].theta
            };
            vertices[i][6] = '{
                radius: paddle_top_right[i].radius + PADDLE_RADIUS_OFFSET, 
                phi:    paddle_top_right[i].phi + PADDLE_PHI_OFFSET, 
                theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET
            };
            vertices[i][7] = '{
                radius: paddle_top_right[i].radius + PADDLE_RADIUS_OFFSET, 
                phi:    paddle_top_right[i].phi, 
                theta:  paddle_top_right[i].theta + PADDLE_THETA_OFFSET
            };
            span_in_theta_dir[i]  = trunc_sub(polar_to_cart(vertices[i][3]), paddle_top_right_cart[i]);
            span_in_phi_dir[i] = trunc_sub(polar_to_cart(vertices[i][1]), paddle_top_right_cart[i]);
        end
endmodule
