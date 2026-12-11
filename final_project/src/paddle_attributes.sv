module paddle_attributes 
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                    = 2     )(
        input       polar_coord_t   paddle_top_right        [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    paddle_top_right_cart   [ 0 : PADDLE_COUNT - 1 ],
        output      polar_coord_t   paddle_normals          [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        output      polar_coord_t   paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // radially front, left, up, right, down, back
        output      cart_coord_t    paddle_center           [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_theta_dir       [ 0 : PADDLE_COUNT - 1 ],
        output      cart_coord_t    span_in_phi_dir         [ 0 : PADDLE_COUNT - 1 ],
        output      polar_coord_t   vertices                [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ]
    );
    paddle_surface_normals #(
        .PADDLE_COUNT(PADDLE_COUNT)         ) normal_vector_gen (
        .paddle_top_right,
        
        .paddle_normals
    );
    paddle_span_and_vertices #(
        .PADDLE_COUNT(PADDLE_COUNT)         ) paddle_center_and_span_vectors (
        .paddle_top_right,

        .paddle_top_right_cart,
        .span_in_theta_dir,
        .span_in_phi_dir,
        .vertices
    );
    paddle_centers #(
        .PADDLE_COUNT(PADDLE_COUNT)         ) surface_mid_points_and_volume_mid_point (
        .paddle_top_right,

        .paddle_center,
        .paddle_surface_center
    );
endmodule
