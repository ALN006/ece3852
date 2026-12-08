// Assumption: eye is RIGHT in front of the ball - keep your eye on the ball
module paddle_surface_brightness
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE                                                = 10,
        parameter   int             LOG_MAX_BRIGHTNESS_SQRT                                         = UNIT_SHIFT,
        parameter   dist_t          MAX_DRAWX                                                       = dist_t'(1024),
        parameter   dist_t          MAX_DRAWY                                                       = dist_t'(1024),
        parameter   cart_coord_t    LIGHT_ORIGIN                                                    = '{ default: '1 },
        parameter   int             PADDLE_COUNT                                                    = 2,                )(
        input       logic           clk,
        input       logic           frame_tick,
        input       cart_coord_2d_t draw,
        input       cart_coord_t    vertices                [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t eye_xy, // assume eye is at (eye_xy.x, eye_xy.y, -2**LOG_EYE_DISTANCE + TOP_LEFT.z)
        input       cart_coord_t    paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // front, left, up, right, down, back
        input       cart_coord_t    paddle_inward_normal_vector [0:PADDLE_COUNT-1],
        input       cart_coord_t    paddle_side_normal_vector [0:PADDLE_COUNT-1][0:4-1] 
        // input paddle information
        output      logic           valid,
        output      dot_t           brightness,
        output      dist_t          paddle_center_z, // Z coord of center of paddle being drawn
    );
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND    = angle_t'(0);// TODO? make this a localparam of color mapper?
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND    = PI;
    // logic done [0:PADDLE_COUNT-1][0:(8*2)-1]; // TODO: consider whether we need this. A briefly unstable output is ok on a once-per-frame calculation
    
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 6 - 1; j++) begin
                if (plot_face[i][j]) begin // the definition of plot_face should restrict it to ONLY have 1 entry be true per paddle
                    brightness = brightnesses[i][j];
                    paddle_center_z = paddle_surface_center[i][j];
                end
            end
        end
        valid = ~(plot_face == '0);
    end

    logic [0:PADDLE_COUNT-1][0:6-1] plot_face;
    logic done;
    // uses division to check whether the dot is inside the plane, needs pipelining
    paddle_is_draw_on_surface #(
        .PADDLE_COUNT(PADDLE_COUNT)
    )(
        .clk,
        .frame_tick,
        .screen_vertices,
        .draw,

        .plot_face,
        .done
    );

    // runs once per frame, but Adi said its internal dir_search uses "pipelining in a trenchcoat"
    dot_t brightnesses [0:PADDLE_COUNT-1][0:6-1];
    paddle_face_brightness_calcs #(
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .PADDLE_COUNT(PADDLE_COUNT),
        .UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
        .UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND)
    )(
        .clk,
        .frame_tick, 
        .paddle_surface_center,

        .brightnesses
    );

    // runs once per frame, fine to not pipeline
    // looking from the center, the vertices are (index 0 to 7): 
    // front top right, bottom right, bottom left, top left, then back top right, bottom right, bottom left, top left
    cart_coord_2d_t screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    paddle_screen_vertices #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .PADDLE_COUNT(PADDLE_COUNT)
    )(
        .clk,
        .vertices,
        .eye_xy,
        .frame_tick,

        .screen_vertices
    );

endmodule