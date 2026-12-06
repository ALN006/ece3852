  module ball_motion
    import geometry_pkg::*;
    #(  parameter   int                 PADDLE_COUNT                                                                    = 2,
        parameter   sphere_t            BALL_AT_RESTART                                                                 = '{ default: '1},
        parameter   cart_coord_t        BALL_RESTART_VELOCITY                                                           = '{ default: '1}  )(
        input       logic               pix_clk,
        input       logic               reset,
        input       logic               frame_tick,
        input       cart_coord_t        paddle_inward_normal_vector     [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t        paddle_top_right_in_cart        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t        paddle_center                   [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t        paddle_span_in_theta_dir        [ 0 : PADDLE_COUNT - 1 ],
        input       cart_coord_t        paddle_span_in_phi_dir          [ 0 : PADDLE_COUNT - 1 ],
        output      sphere_t            ball,
        output      logic [ 15 : 0 ]    scores                          [ 0 : 1 ]
    );
    cart_coord_t ball_v_acc_paddles;
    collision_handler #(
        .PADDLE_COUNT(PADDLE_COUNT)                         ) ball_paddle_collision_handler (
        .paddle_inward_normal_vector,
        .paddle_center,
        .paddle_span_in_phi_dir,
        .paddle_top_right_in_cart,
        .paddle_span_in_theta_dir,
        .ball,
        .prev_ball_v,

        .ball_v_acc_paddles
    );
    cart_coord_t prev_ball_v;
    update_ball_pos_and_scores #(
        .BALL_AT_RESTART(BALL_AT_RESTART),
        .BALL_RESTART_VELOCITY(BALL_RESTART_VELOCITY)       ) ball_wall_collision_handler (
        .pix_clk, .reset,
        .frame_tick,
        .ball_v_wo_acc_walls(ball_v_acc_paddles),

        .prev_ball_v,
        .ball, .scores
    );
endmodule
