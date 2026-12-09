module ball_surface_future // NOTE: surface is being approximaed as a plane intersecting ball at half radius from center
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE    = 10,    
        parameter   int             LOOKAHEAD           = 9,
        parameter   cart_coord_2d_t MAX_DRAW            = '{ x: dist_t'(1024), y: dist_t'(1024) }     )(   
        input       sphere_t        ball,
        input       cart_coord_2d_t draw,
        output      logic           valid,
        output      cart_coord_t    future_surface
    );
    cart_coord_2d_t future_draw;
    forward_index_2d #(
        .INDEX_1D(dist_t),
        .LOOKAHEAD(LOOKAHEAD),
        .BOUND1(MAX_DRAW.x + dist_t'(1)), .BOUND2(MAX_DRAW.y + dist_t'(1))              ) future_draw_coords (
        .x(draw.x), .y(draw.y),

        .fwd_x(future_draw.x), .fwd_y(future_draw.y)
    );
    cart_coord_2d_t draw_wrt_eye,       future_draw_wrt_eye;
    cart_coord_2d_t surface_wrt_eye_xy, future_surface_wrt_eye_xy;
    dist_t          intersecting_plane_dist_wrt_eye;
    always_comb begin 
        draw_wrt_eye        = trunc_sub_2d(
            trunc_add_2d(draw, '{ x: TOP_LEFT.x, y: TOP_LEFT.y}),           // conversion to world coords
            '{ x: ball.center.x, y: ball.center.y }
        );
        future_draw_wrt_eye = trunc_sub_2d(
            trunc_add_2d( future_draw, '{ x: TOP_LEFT.x, y: TOP_LEFT.y}),   // conversion to world coords
            '{ x: ball.center.x, y: ball.center.y }
        );
        intersecting_plane_dist_wrt_eye = dist_t'((ball.center.z - TOP_LEFT.z + dist_t'(1 << LOG_EYE_DISTANCE) - dist_t'(ball.radius >> 1)));
        surface_wrt_eye_xy = '{
            x: dist_t'((2*DIST_WIDTH)'(intersecting_plane_dist_wrt_eye * draw_wrt_eye.x) >>> LOG_EYE_DISTANCE),
            y: dist_t'((2*DIST_WIDTH)'(intersecting_plane_dist_wrt_eye * draw_wrt_eye.y) >>> LOG_EYE_DISTANCE)
        };
        future_surface_wrt_eye_xy = '{
            x: dist_t'((2*DIST_WIDTH)'(intersecting_plane_dist_wrt_eye * future_draw_wrt_eye.x) >>> LOG_EYE_DISTANCE),
            y: dist_t'((2*DIST_WIDTH)'(intersecting_plane_dist_wrt_eye * future_draw_wrt_eye.y) >>> LOG_EYE_DISTANCE)
        };
        future_surface = '{
            x: future_surface_wrt_eye_xy.x + ball.center.x,
            y: future_surface_wrt_eye_xy.y + ball.center.y,
            z: dist_t'(ball.center.z - dist_t'(ball.radius >> 1))
        };
        valid = (
            (
                (2*DIST_WIDTH + 1)'(surface_wrt_eye_xy.x * surface_wrt_eye_xy.x) 
                + (2*DIST_WIDTH + 1)'(surface_wrt_eye_xy.y*surface_wrt_eye_xy.y)
            ) 
            <= (2*DIST_WIDTH + 1)'(ball.radius * ball.radius)
        );
    end
endmodule
