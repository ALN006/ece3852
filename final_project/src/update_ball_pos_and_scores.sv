module update_ball_pos_and_scores
    import geometry_pkg::*;
    #(  parameter   sphere_t            BALL_AT_RESTART         = '{ default: '1},
        parameter   cart_coord_t        BALL_RESTART_VELOCITY   = '{ default: '1} )(
        input       logic               pix_clk,
        input       logic               reset,
        input       logic               frame_tick,
        input       cart_coord_t        ball_v_wo_acc_walls,
        output      cart_coord_t        prev_ball_v,
        output      sphere_t            ball,
        output      logic [ 15 : 0 ]    scores [ 0 : 1 ]
    );

    cart_coord_t ball_v;
    assign ball_v = '{ 
        x: ( (( ball.center.x + ball_v_wo_acc_walls.x - ball.radius <= TOP_LEFT.x ) && (ball_v_wo_acc_walls.x < dist_t'(0))) 
            || (( ball.center.x + ball_v_wo_acc_walls.x + ball.radius >= -TOP_LEFT.x ) && (ball_v_wo_acc_walls.x > dist_t'(0))) ) 
            ? -ball_v_wo_acc_walls.x : ball_v_wo_acc_walls.x,
        y: ( (( ball.center.y + ball_v_wo_acc_walls.y - ball.radius <= TOP_LEFT.y ) && (ball_v_wo_acc_walls.y < dist_t'(0))) 
            || (( ball.center.y + ball_v_wo_acc_walls.y + ball.radius >= -TOP_LEFT.y ) && (ball_v_wo_acc_walls.y > dist_t'(0))) ) 
            ? -ball_v_wo_acc_walls.y : ball_v_wo_acc_walls.y,
        z: ( (( ball.center.z + ball_v_wo_acc_walls.z - ball.radius <= TOP_LEFT.z ) && (ball_v_wo_acc_walls.z < dist_t'(0))) 
            || (( ball.center.z + ball_v_wo_acc_walls.z + ball.radius >= -TOP_LEFT.z ) && (ball_v_wo_acc_walls.z > dist_t'(0))) ) 
            ? -ball_v_wo_acc_walls.z : ball_v_wo_acc_walls.z
    };

    always_ff @( posedge pix_clk ) begin 
        if (reset == 1'b1) begin 
            ball         <= BALL_AT_RESTART;
            prev_ball_v  <= BALL_RESTART_VELOCITY;
            scores       <= '{ '0, '0 };
        end else begin
            if (frame_tick == 1'b1) begin 
                ball.center <= trunc_add(ball.center, ball_v);
                prev_ball_v <= ball_v;
                scores[0] <= ( ball.center.x + ball_v_wo_acc_walls.x - ball.radius <= TOP_LEFT.x ) ? scores[0] + 1 : scores[0];
                scores[1] <= ( ball.center.x + ball_v_wo_acc_walls.x + ball.radius >= -TOP_LEFT.x ) ? scores[1] + 1 : scores[1];
            end
        end
    end
endmodule
