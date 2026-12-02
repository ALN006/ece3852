/* verilator lint_off UNUSEDPARAM */   
module ball_motion
    import geometry_pkg::*; // abandon the * import as soon as more than 1 package is ever used because it is a slipery slop
    #(  parameter   int                                 PADDLE_COUNT                                                                    = 2,
        parameter   sphere_t                            BALL_AT_RESTART                                                                 = '{ default: '1},
        parameter   cart_coord_t                        BALL_RESTART_VELOCITY                                                           = '{ default: '1}  )(
        input       logic                               pix_clk,
        input       logic                               reset,
        input       logic                               frame_tick,
        input       cart_coord_t                        paddle_inward_normal_vector     [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t                        paddle_top_right_in_cart        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t                        paddle_center                   [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t                        paddle_span_in_theta_dir        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t                        paddle_span_in_phi_dir          [ 0 : PADDLE_COUNT - 1 ],
        output      sphere_t                            ball
    );
    cart_coord_t ball_velocity;
    always @( posedge pix_clk ) begin 
        if (reset == 1'b1) begin 
            ball            <= BALL_AT_RESTART;
            ball_velocity   <= BALL_RESTART_VELOCITY;
        end else begin
            if (frame_tick == 1'b1) begin 
                ball.center <= trunc_add(ball.center, next_ball_velocity); // using next ball velocity should prevent the inifinate speed up glitch
                ball_velocity <= '{
                    x: ( ((ball.center.x + next_ball_velocity.x - ball.radius <= TOP_LEFT.x ) && (next_ball_velocity.x < dist_t'(0))) 
                        || (( ball.center.x + next_ball_velocity.x + ball.radius >= -TOP_LEFT.x ) && (next_ball_velocity.x > dist_t'(0))) ) 
                        ? -next_ball_velocity.x : next_ball_velocity.x,
                    y: ( ((ball.center.y + next_ball_velocity.y - ball.radius <= TOP_LEFT.y ) && (next_ball_velocity.y < dist_t'(0))) 
                        || (( ball.center.y + next_ball_velocity.y + ball.radius >= -TOP_LEFT.y ) && (next_ball_velocity.y > dist_t'(0))) ) 
                        ? -next_ball_velocity.y : next_ball_velocity.y,
                    z: ( ((ball.center.z + next_ball_velocity.z - ball.radius <= TOP_LEFT.z ) && (next_ball_velocity.z < dist_t'(0))) 
                        || (( ball.center.z + next_ball_velocity.z + ball.radius >= -TOP_LEFT.z ) && (next_ball_velocity.z > dist_t'(0))) ) 
                        ? -next_ball_velocity.z : next_ball_velocity.z
                };
            end
        end
    end
    cart_coord_t    next_ball_velocity; // TODO: ask prof cheng if use before declartion (line wise) is ok
    collision_handler #(
        .PADDLE_COUNT(PADDLE_COUNT)
    ) ball_paddle_collision_handler (
        .paddle_inward_normal_vector,
        .paddle_center,
        .paddle_span_in_phi_dir,
        .paddle_top_right_in_cart,
        .paddle_span_in_theta_dir,
        .ball,
        .current_ball_velocity(ball_velocity),

        .next_ball_velocity
    );
endmodule
