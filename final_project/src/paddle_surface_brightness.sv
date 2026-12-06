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
   


    logic signed [INPUT_WIDTH-1:0] dividends     [0:PADDLE_COUNT][0:12-1]; // TODO: determine how many bits these need and set width accordingly
    logic signed [INPUT_WIDTH-1:0] divisors      [0:PADDLE_COUNT][0:12-1];
    logic begin_division;
    dist_t x1 [0:PADDLE_COUNT-1][0:12-1];
    dist_t y1 [0:PADDLE_COUNT-1][0:12-1];
    dist_t y2 [0:PADDLE_COUNT-1][0:12-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin // test 0-1, 1-2, 2-3, 3-0, 4-5, 5-6, 6-7, 7-4, 0-4, 1-5, 2-6, 3-7
            for (int j = 0; j < 8; j++) begin // I don't love my notation here, but it's still slightly more compact than straight up defining each of the 12 case individually
                if (j != 3 && j != 7) begin 
                    // define vertex connections of inner rectangle
                    dividends[i][j] = (screen_vertices[i][j+1].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j] = screen_vertices[i][j+1].y - screen_vertices[i][j].y;
                    
                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j+1].y;

                    // define connections between inner and outer rectangle vertices
                    dividends[i][j+8] = (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j+8] = screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                    x1[i][j+8] = screen_vertices[i][j].x;
                    y1[i][j+8] = screen_vertices[i][j].y;
                    y2[i][j+8] = screen_vertices[i][j+4].y;
                end else begin
                    // define special case vertex connection of outer rectangle
                    dividends[i][j] = (screen_vertices[i][j-3].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j] = screen_vertices[i][j-3].y - screen_vertices[i][j].y;

                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j-3].y;

                    // define connections between inner and outer rectangle vertices
                    dividends[i][j+8] = (screen_vertices[i][j+4].x - screen_vertices[i][j].x) * (draw.y - screen_vertices[i][j].y);
                    divisors[i][j+8] = screen_vertices[i][j+4].y - screen_vertices[i][j].y;

                    x1[i][j] = screen_vertices[i][j].x;
                    y1[i][j] = screen_vertices[i][j].y;
                    y2[i][j] = screen_vertices[i][j-3].y;
                end
            end
        end
    end

    logic busy [0:PADDLE_COUNT-1][0:12-1];
    logic done [0:PADDLE_COUNT-1][0:12-1];
    logic [INPUT_WIDTH-1:0] quotients [0:PADDLE_COUNT-1][0:12-1];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin
            for (genvar j = 0; j < 12; j++) begin
                divider #(
                    .INPUT_WIDTH(INPUT_WIDTH) // TODO: set the INPUT_WIDTH as needed
                )(
                    .clk,
                    .rst_n(reset), // TODO: pass an actual reset signal for this
                    .req(frame_tick), // TODO: consider some delay on this to allow the combinational logic above to finish before values get latched
                    .is_signed(1'b1),
                    .dividend(dividends[i][j]),
                    .divisor(divisors[i][j]),

                    .busy(busy[i][j]),
                    .done(done[i][j]),
                    .div_by_zero(),
                    .quotient(quotients[i][j]),
                    .remainder()
                );
            end
        end
    endgenerate

    logic lines_intercepted [0:PADDLE_COUNT-1][0:12-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 12; j++) begin
                if (done[i][j] && ~busy[i][j] && ((y1[i][j] > draw.y) ^ (y2[i][j] > draw.y) && (x < quotients[i][j] + x1[i][j]))) begin
                    lines_intercepted[i][j] = 1'b1;
                end else begin
                    lines_intercepted[i][j] = 1'b0;
                end
            end
        end
    end

    logic consider_face [0:PADDLE_COUNT][0:6-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 6 - 1; j++) begin
                case (j) // written to match the order of paddle_surface_center (front, left, up, right, down, back)
                    0: consider_face[i][j] = (paddle_inward_normal_vector[i].z < 0) ? 1'b1 : 1'b0;
                    1: consider_face[i][j] = (paddle_side_normal_vector[i][j-1].z < 0) ? 1'b1 : 1'b0;
                    2: consider_face[i][j] = (paddle_side_normal_vector[i][j-1].z < 0) ? 1'b1 : 1'b0;
                    3: consider_face[i][j] = (paddle_side_normal_vector[i][j-1].z < 0) ? 1'b1 : 1'b0;
                    4: consider_face[i][j] = (paddle_side_normal_vector[i][j-1].z < 0) ? 1'b1 : 1'b0;
                    5: consider_face[i][j] = (paddle_inward_normal_vector[i].z > 0) ? 1'b1 : 1'b0;
                endcase
            end  // TODO: make the logical assessment of "lines_intercepted" actually evaulate whether there's two interceptions
            if (consider_face[i][0] && lines_intercepted[i][0] && lines_intercepted[i][1] && lines_intercepted[i][2] && lines_intercepted[i][3]) begin

            end else if (consider_face[i][1] && lines_intercepted[i][2] && lines_intercepted[i][6] && lines_intercepted[i][10] && lines_intercepted[i][11]) begin

            end else if (consider_face[i][2] && lines_intercepted[i][3] && lines_intercepted[i][7] && lines_intercepted[i][8] && lines_intercepted[i][11]) begin

            end else if (consider_face[i][3] && (lines_intercepted[i][0] ^ lines_intercepted[i][4] ^ lines_intercepted[i][8] ^ lines_intercepted[i][9])) begin

            end else if (consider_face[i][4] && lines_intercepted[i][1] && lines_intercepted[i][5] && lines_intercepted[i][9] && lines_intercepted[i][10]) begin

            end else if (consider_face[i][5] && lines_intercepted[i][3] && lines_intercepted[i][7] && lines_intercepted[i][8] && lines_intercepted[i][11]) begin
            
            end
        end
    end
    


    // looking from the center, the vertices are (index 0 to 7): 
    // front top right, bottom right, bottom left, top left, then back top right, bottom right, bottom left, top left
    cart_coord_2d_t screen_vertices[0:PADDLE_COUNT-1][0:8-1];
    // logic done [0:PADDLE_COUNT-1][0:(8*2)-1]; // TODO: consider whether we need this. A briefly unstable output is ok on a once-per-frame calculation
    paddle_screen_vertices #(
        .LOG_EYE_DISTANCE(LOG_EYE_DISTANCE),
        .PADDLE_COUNT(PADDLE_COUNT)
    )(
        .vertices,
        .eye_xy,
        .frame_tick,

        .screen_vertices,
        .done()
    );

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
endmodule