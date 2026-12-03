// TODO: get to work nick, you got this
import geometry_pkg::*;

// Assumption: eye is RIGHT in front of the ball - keep your eye on the ball
module paddle_surface_brightness #(
        parameter int LOG_EYE_DISTANCE = 10,
        parameter int LOG_MAX_BRIGHTNESS_SQRT = UNIT_SHIFT,
        parameter dist_t MAX_DRAWX = dist_t'(1024),
        parameter dist_t MAX_DRAWY = dist_t'(1024),
        parameter cart_coord_t LIGHT_ORIGIN = '{ default: '1 },
        parameter int PADDLE_COUNT = 2
    )(
        input logic clk,
        input cart_coord_2d_t draw,
        input cart_coord_t vertices[0:PADDLE_COUNT-1][0:8-1],
        input angle_t light_theta [0:(PADDLE_COUNT*6)-1],
        input angle_t light_phi [0:(PADDLE_COUNT*6)-1],
        input cart_coord_2d_t eye_xy, // assume eye is at (eye_x, eye_y, 2**LOG_EYE_DISTANCE)
        input cart_coord_t paddle_surface_center [0:PADDLE_COUNT-1][0:6-1], // front, left, up, right, down, back

        // input paddle information

        output logic valid,
        output dot_t brightness
    );
    cart_coord_t surface_points [(PADDLE_COUNT*6)-1:0]; // TODO: verify that this different shape definition will work with the definition in paddle_attributes
    cart_coord_t cart_normal_unit_vector [0:(PADDLE_COUNT*6)-1];
    cart_coord_t cart_light_unit_vector [0:(PADDLE_COUNT*6)-1];    
    polar_coord_t polar_light_unit_vector [0:(PADDLE_COUNT*6)-1];


    cart_coord_t eye_to_vertices[0:PADDLE_COUNT-1][0:8-1];
    always_comb begin
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 8; j++) begin
                eye_to_vertices[i][j] = '{
                    x: vertices[i][j].x - eye_xy.x,
                    y: vertices[i][j].y - eye_xy.y,
                    z: vertices[i][j].z - 2**LOG_EYE_DISTANCE
                }; // when solving, multiply first, THEN divide

            end
        end
    end

    logic req [0:PADDLE_COUNT-1][0:8-1];
    cart_coord_t last_eye_to_vertices[0:PADDLE_COUNT-1][0:8-1];

    always_ff @(posedge clk) begin // drive the request to our dividers
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            for (int j = 0; j < 8; j++) begin
                if (last_eye_to_vertices[i][j] != eye_to_vertices[i][j]) begin
                    req[i][j] <= 1'b1;
                end else begin
                    req[i][j] <= 1'b0;
                end
            end
        end
        last_eye_to_vertices[i][j] <= eye_to_vertices[i][j];
    end

    cart_coord_2d_t screen_vertices[0:PADDLE_COUNT-1][0:8-1];
    logic done [0:PADDLE_COUNT-1][0:(8*2)-1];
    generate
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin: similar_triangle_calcs
            for (genvar j = 0; j < 8; j++) begin: calc_cols
                divider #(
                    .INPUT_WIDTH(DIST_WIDTH)
                ) paddle_division_x (
                    .dividend(eye_to_vertices[i][j].x * 2**LOG_EYE_DISTANCE),
                    .divisor(2**LOG_EYE_DISTANCE + eye_to_vertices[i][j].z),
                    .clk,
                    .req(req[i][j]),
                    .reset(), //TODO: pull in an actual reset signal

                    .quotient(screen_vertices[i][j].x),
                    .done(done[i][j*2])
                );

                divider #(
                    .INPUT_WIDTH(DIST_WIDTH)
                ) paddle_division_y (
                    .dividend(eye_to_vertices[i][j].y * 2**LOG_EYE_DISTANCE),
                    .divisor(2**LOG_EYE_DISTANCE + eye_to_vertices[i][j].z),
                    .clk,
                    .req(req[i][j]),
                    .reset(), //TODO: pull in an actual reset signal

                    .quotient(screen_vertices[i][j].y),
                    .done(done[i][j*2 + 1])
                );
            end
        end
    endgenerate
    logic [COLOR_BITS-1:0] shaded_red [0:(PADDLE_COUNT*6)-1];
    logic [COLOR_BITS-1:0] shaded_green [0:(PADDLE_COUNT*6)-1];
    logic [COLOR_BITS-1:0] shaded_blue [0:(PADDLE_COUNT*6)-1];

    cart_coord_t    inward_normals  [0:PADDLE_COUNT-1];
    cart_coord_t    side_normals    [0:PADDLE_COUNT-1][0:4-1]; // radially left, up, right, down

    generate // generate for loop structure inspired by the following: https://stackoverflow.com/questions/33899691/instantiate-modules-in-generate-for-loop-in-verilog
        for (genvar i = 0; i < PADDLE_COUNT; i++) begin : normal_vector_calcs
            paddle_surface_normals #( // TODO: change this to pull the info using paddle_attributes
                .PADDLE_COUNT(PADDLE_COUNT)
            ) normal_calcs (
                .paddle_top_right(paddles[i]),
                
                .inward_normals,
                .side_normals
            );
        end
        for (genvar i = 0; i < (6 * PADDLE_COUNT); i++) begin : face_vector_calcs
            shading_calc #( // TODO: change these inputs to outputs so the module instantiation can be handled elsewhere
                .COLOR_WIDTH(COLOR_WIDTH),
                .LOG_MAX_BRIGHTNESS(LOG_MAX_BRIGHTNESS_SQRT*2)
            ) shading_calcs (
                .brightness(dot(cart_normal_unit_vector, cart_light_unit_vector)),
                .red(4'hF), .green(4'hF), .blue(4'hF), // TODO: decide if we want to control paddle color. Setting to grayscale for now

                .shaded_red(shaded_red[i]), .shaded_green(shaded_green[i]), .shaded_blue(shaded_blue[i])
            );
        end 
    endgenerate
endmodule


        // for (int i = 0; i < PADDLE_COUNT * 6; i++) begin
        //     polar_light_unit_vector[i] = '{
        //         radius:     1'b1 << UNIT_SHIFT;
        //         theta:      light_theta[i]; // TODO: make sure this order matches the order of the paddle normals
        //         phi:        light_phi[i];
        //     };
        //     cart_light_unit_vector[i] = polar_to_cart(polar_light_unit_vector[i]);
        //     if (i < 4) begin
        //         cart_normal_unit_vector[i] = side_normals[i];
        //     end else if (i < 6) begin
        //         cart_normal_unit_vector[i] = inward_normals[i-4];
        //     end else if () begin
        //         cart_normal_unit_vector = ;
        //     end
        // end