module paddle_surface_brightness // Assume: eye is at (eye_xy.x, eye_xy.y, -2**LOG_EYE_DISTANCE + TOP_LEFT.z)
    import geometry_pkg::*;
    #(  parameter   int             LOG_EYE_DISTANCE        = 10,
        parameter   int             LOG_MAX_BRIGHTNESS_SQRT = UNIT_SHIFT,
        parameter   cart_coord_2d_t MAX_DRAW                = '{ x: dist_t'(1024), y: dist_t'(1024) },
        parameter   cart_coord_t    LIGHT_ORIGIN            = '{ default: '1 },
        parameter   int             PADDLE_COUNT            = 2                                         )(
        input       logic           clk,
        input       logic           frame_tick,
        input       cart_coord_2d_t draw,
        input       cart_coord_t    vertices                [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ],
        input       cart_coord_2d_t eye_xy,
        input       cart_coord_t    paddle_surface_center   [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // front, left, up, right, down, back
        input       polar_coord_t   paddle_normals          [ 0 : PADDLE_COUNT - 1 ][ 0 : 6 - 1 ], // front, left, up, right, down, back
        output      logic           valid,
        output      dot_t           brightness,
        output      dist_t          paddle_center_z // Z coord of center of paddle being drawn
    );
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND    = angle_t'(0);// TODO? make this a localparam of color mapper?
    localparam  angle_t UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND    = PI;
    
    always_ff @(posedge clk) begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 6; j++) begin
                if (plot_face[i][j]) begin // the definition of plot_face should restrict it to ONLY have 1 entry be true per paddle
                    brightness <= brightnesses[i][j];
                    paddle_center_z <= paddle_surface_center[i][j].z;
                end
            end
        end
        valid <= ~(plot_face == '0);
    end

    logic [ PADDLE_COUNT - 1 : 0 ][ 6 - 1 : 0 ] plot_face;
    paddle_plot_face #(
        .PADDLE_COUNT(PADDLE_COUNT),
        .MAX_DRAW(MAX_DRAW)             ) which_face_is_draw_on (
        .clk,
        .screen_vertices,
        .draw,
        .paddle_normals,

        .plot_face
    );

    dot_t brightnesses [0:PADDLE_COUNT-1][0:6-1];
    paddle_face_brightness_calcs #(
        .LOG_MAX_BRIGHTNESS_SQRT(LOG_MAX_BRIGHTNESS_SQRT),
        .LIGHT_ORIGIN(LIGHT_ORIGIN),
        .PADDLE_COUNT(PADDLE_COUNT),
        .UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_LOWER_BOUND),
        .UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND(UNIT_VECTOR_SEARCH_ANGLE_UPPER_BOUND)
    )   paddle_face_brightnesses (
        .clk,
        .req(frame_tick), 
        .paddle_surface_center,
        .paddle_normals,

        .brightnesses
    );

    // runs once per frame, fine to not pipeline
    // looking from the center, the vertices are (index 0 to 7): 
    // front top right, bottom right, bottom left, top left, then back top right, bottom right, bottom left, top left
    cart_coord_2d_t screen_vertices [ 0 : PADDLE_COUNT - 1 ][ 0 : 8 - 1 ];
    paddle_screen_vertices #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .PADDLE_COUNT(PADDLE_COUNT)
    )   paddle_screen_vertex_calcs (
        .clk,
        .vertices,
        .eye_xy,
        .frame_tick,

        .screen_vertices
    );

endmodule
