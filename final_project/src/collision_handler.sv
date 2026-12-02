// TODO: confirm that this module meets timing and consider what to do when a module such as this doesnt meet timing (pipeline or slower clock or other)
/* verilator lint_off ALWCOMBORDER */
module collision_handler
    import geometry_pkg::*;
    #(  parameter   int             PADDLE_COUNT                                                = 2 )(
        input       cart_coord_t    paddle_top_right_in_cart        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    paddle_inward_normal_vector     [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    paddle_center                   [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    paddle_span_in_theta_dir        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t    paddle_span_in_phi_dir          [ 0 : PADDLE_COUNT - 1 ],
        input       sphere_t        ball,
        input       cart_coord_t    current_ball_velocity,
        output      cart_coord_t    next_ball_velocity
    );
    logic [ PADDLE_COUNT - 1 : 0 ]   hit;
    logic           found                               [ 0 : PADDLE_COUNT - 1 ]; 
    dot_t           ball_velocity_dot_paddle_normal     [ 0 : PADDLE_COUNT - 1 ];
    cart_coord_t    ball_offset_vector                  [ 0 : PADDLE_COUNT - 1 ];
    dist_t          ball_distance_from_paddle_center    [ 0 : PADDLE_COUNT - 1 ];  
    dot_t           in_theta_dir                        [ 0 : PADDLE_COUNT - 1 ];  
    dot_t           upper_bound_in_theta_dir            [ 0 : PADDLE_COUNT - 1 ];
    dot_t           in_phi_dir                          [ 0 : PADDLE_COUNT - 1 ];
    dot_t           upper_bound_in_phi_dir              [ 0 : PADDLE_COUNT - 1 ];  
    always_comb begin
        next_ball_velocity = current_ball_velocity;
        hit[0] = (( dot_t'(0)       < in_theta_dir[0])                                                                          
            &&  (   in_theta_dir[0] < upper_bound_in_theta_dir[0])                                                              
            &&  (   dot_t'(0)       < in_phi_dir[0])                                                                            
            &&  (   in_phi_dir[0]   < upper_bound_in_phi_dir[0])                                                                
            &&  (-(ball.radius + PADDLE_HALF_RADIUS_OFFSET) < ball_distance_from_paddle_center[0])  
            &&  ( ball_distance_from_paddle_center[0] < (ball.radius + PADDLE_HALF_RADIUS_OFFSET))
        );
        found[0] = hit[0];
        for (int i = 1; i < PADDLE_COUNT; i++) begin
            hit[i] = (( dot_t'(0)       < in_theta_dir[i])                                                                          
                &&  (   in_theta_dir[i] < upper_bound_in_theta_dir[i])                                                              
                &&  (   dot_t'(0)       < in_phi_dir[i])                                                                            
                &&  (   in_phi_dir[i]   < upper_bound_in_phi_dir[i])                                                                
                &&  (-(ball.radius + PADDLE_HALF_RADIUS_OFFSET) < ball_distance_from_paddle_center[i])  
                &&  ( ball_distance_from_paddle_center[i] < (ball.radius + PADDLE_HALF_RADIUS_OFFSET))
                &&  ~found[i-1] // TODO: this collision resolution may not meet timing, maybe think of another way
            );
            found[i] = hit[i] | found[i-1]; // TODO: check if this meets timing
        end
        for (int i = 0; i < PADDLE_COUNT; i++) begin 
            ball_distance_from_paddle_center[i] = udot( trunc_sub( ball.center, paddle_center[i] ), paddle_inward_normal_vector[i] );
            ball_offset_vector[i]               = trunc_sub(ball.center,        paddle_top_right_in_cart[i]);
            in_theta_dir[i]                     = dot(paddle_span_in_theta_dir[i],   ball_offset_vector[i]);
            upper_bound_in_theta_dir[i]         = dot(paddle_span_in_theta_dir[i],   paddle_span_in_theta_dir[i]);
            in_phi_dir[i]                       = dot(paddle_span_in_phi_dir[i],     ball_offset_vector[i]);
            upper_bound_in_phi_dir[i]           = dot(paddle_span_in_phi_dir[i],     paddle_span_in_phi_dir[i]);
            ball_velocity_dot_paddle_normal[i]  = dot( paddle_inward_normal_vector[i] , current_ball_velocity );
            if (hit[i] == 1'b1 && ball_velocity_dot_paddle_normal[i] < dot_t'(0)) next_ball_velocity = trunc_add(current_ball_velocity, '{
                    x: dist_t'((-2 * paddle_inward_normal_vector[i].x * ball_velocity_dot_paddle_normal[i]) >>> ( 2*UNIT_SHIFT )),
                    y: dist_t'((-2 * paddle_inward_normal_vector[i].y * ball_velocity_dot_paddle_normal[i]) >>> ( 2*UNIT_SHIFT )),
                    z: dist_t'((-2 * paddle_inward_normal_vector[i].z * ball_velocity_dot_paddle_normal[i]) >>> ( 2*UNIT_SHIFT ))
                });
        end
    end
endmodule
