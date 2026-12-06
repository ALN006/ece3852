module paddle_motion 
    import geometry_pkg::*;
    #(  parameter   int                     PADDLE_COUNT                                    = 2,
        parameter   polar_coord_t           PADDLE_AT_RESTART                               = '{ default: '1},
        parameter   dist_t                  RADIUS_BUTTON_INCR                              = 2,
        parameter   angle_t                 ANGLE_BUTTON_INCR                               = 2                 )(
        input       logic                   pix_clk,
        input       logic                   reset,
        input       logic                   frame_tick,
        input       logic [ 6  - 1 : 0 ]    buttons             [ 0 : PADDLE_COUNT  - 1 ],
        output      polar_coord_t           paddle_top_right    [ 0 : PADDLE_COUNT  - 1 ]
    );
    always_ff @( posedge pix_clk ) begin 
        if ( reset == 1'b1 ) begin 
            for (int i = 0; i < PADDLE_COUNT; i++) paddle_top_right[i] <= PADDLE_AT_RESTART;    // TODO: CONSIDER: having paddles start at diferent places
        end else begin 
            if (frame_tick == 1'b1) begin 
                for (int i = 0; i < PADDLE_COUNT; i++) begin
                    if ( buttons[i][0] == 1'b1 ) begin 
                        paddle_top_right[i].radius <= (paddle_top_right[i].radius < dist_t'(240)) ? paddle_top_right[i].radius + RADIUS_BUTTON_INCR : paddle_top_right[i].radius;
                    end else if ( buttons[i][1] == 1'b1 ) begin
                            paddle_top_right[i].radius <= (paddle_top_right[i].radius > -dist_t'(240)) ? paddle_top_right[i].radius - RADIUS_BUTTON_INCR : paddle_top_right[i].radius;
                        end
                    if ( buttons[i][2] == 1'b1 ) begin 
                        paddle_top_right[i].theta <= paddle_top_right[i].theta + ANGLE_BUTTON_INCR;
                    end else if ( buttons[i][3] == 1'b1 ) begin
                            paddle_top_right[i].theta <= paddle_top_right[i].theta - ANGLE_BUTTON_INCR;
                        end
                    if ( buttons[i][4] == 1'b1 ) begin 
                        paddle_top_right[i].phi <= paddle_top_right[i].phi + ANGLE_BUTTON_INCR;
                    end else if ( buttons[i][5] == 1'b1 ) begin
                            paddle_top_right[i].phi <= paddle_top_right[i].phi - ANGLE_BUTTON_INCR;
                        end
                end
            end
        end
    end 
endmodule
