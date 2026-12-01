// TODO: get to work nick, you got this
import geometry_pkg::*;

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
        // input paddle information

        output logic valid,
        output dot_t brightness
    );
    cart_coord_t surface_points [(PADDLE_COUNT*6)-1:0]; // TODO: verify that this different shape definition will work with the definition in paddle_attributes
    cart_coord_t cart_normal_unit_vector [0:(PADDLE_COUNT*6)-1];
    cart_coord_t cart_light_unit_vector [0:(PADDLE_COUNT*6)-1];    
    polar_coord_t polar_light_unit_vector [0:(PADDLE_COUNT*6)-1];

    always_comb begin
        // comment names for each surface point derived from the vertices which enclose it
        for (int i = 0; i < PADDLE_COUNT * 6; i++) begin
            polar_light_unit_vector[i] = '{
                radius:     1'b1 << UNIT_SHIFT;
                theta:      light_theta[i]; // TODO: make sure this order matches the order of the paddle normals
                phi:        light_phi[i];
            };
            cart_light_unit_vector[i] = polar_to_cart(polar_light_unit_vector[i]);
            if (i < 4) begin
                cart_normal_unit_vector[i] = side_normals[i];
            end else if (i < 6) begin
                cart_normal_unit_vector[i] = inward_normals[i-4];
            end else if () begin
                cart_normal_unit_vector = ;
            end
            end
        end
    end

    logic [COLOR_BITS-1:0] shaded_red [0:(PADDLE_COUNT*6)-1];
    logic [COLOR_BITS-1:0] shaded_green [0:(PADDLE_COUNT*6)-1];
    logic [COLOR_BITS-1:0] shaded_blue [0:(PADDLE_COUNT*6)-1];

    cart_coord_t    inward_normals  [0:PADDLE_COUNT-1];
    cart_coord_t    side_normals    [0:PADDLE_COUNT-1][0:4-1]; // radially left, up, right, down
    angle_t         light_theta     [0:(PADDLE_COUNT*6)-1];
    angle_t         light_phi       [0:(PADDLE_COUNT*6)-1];;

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
            dir_search_3d #(
                // The default parameters look fine for now, update if needed, but these aren't otherwise passed to this module
            ) face_calcs (
                .clk,
                .LIGHT_SOURCE_ORIGIN,
                .destination(surface_points[i]),
                .reset,

                .theta(light_theta[i]),
                .phi(light_phi[i])
            );

            shading_calc #(
                .COLOR_WIDTH(COLOR_WIDTH),
                .LOG_MAX_BRIGHTNESS(LOG_MAX_BRIGHTNESS_SQRT*2)
            ) shading_calcs (
                .brightness(dot(cart_normal_unit_vector, cart_light_unit_vector)),
                .red(4'hF), .green(4'hF), .blue(4'hF), // TODO: decide if we want to control paddle color. Setting to grayscale for now

                .shaded_red(shaded_red[i]), .shaded_green(shaded_green[i]), .shaded_blue(shaded_blue[i])
            );
        end 
    endgenerate
    paddle_attributes #(

    ) paddle_attribute_checks (

    );
endmodule



            // normal_inward_unit_vector[0 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 1357
            //     phi:       ((paddles[i].phi + PADDLE_HALF_PHI_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + PADDLE_HALF_PHI_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].phi + PADDLE_HALF_PHI_OFFSET), 
            //     theta:     ((paddles[i].theta + ANGLE_WIDTH'(90)) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + ANGLE_WIDTH'(90) - ANGLE_WIDTH'(360)) : (paddles[i].theta + ANGLE_WIDTH'(90))
            // };
            // normal_inward_unit_vector[1 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 1256
            //     phi:       ((paddles[i].phi + ANGLE_WIDTH'(90)) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + ANGLE_WIDTH'(90) - ANGLE_WIDTH'(360)) : (paddles[i].phi + ANGLE_WIDTH'(90)),
            //     theta:     ((paddles[i].theta + PADDLE_HALF_THETA_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + PADDLE_HALF_THETA_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].theta + PADDLE_HALF_THETA_OFFSET)
            // };
            // normal_inward_unit_vector[2 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 2468
            //     phi:       ((paddles[i].phi + PADDLE_HALF_PHI_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + PADDLE_HALF_PHI_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].phi + PADDLE_HALF_PHI_OFFSET), 
            //     theta:     ((paddles[i].theta + ANGLE_WIDTH'(270)) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + ANGLE_WIDTH'(270) - ANGLE_WIDTH'(360)) : (paddles[i].theta + ANGLE_WIDTH'(270))
            // };
            // normal_inward_unit_vector[3 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 3478
            //     phi:       ((paddles[i].phi + ANGLE_WIDTH'(90)) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + ANGLE_WIDTH'(90) - ANGLE_WIDTH'(360)) : (paddles[i].phi + ANGLE_WIDTH'(90)),
            //     theta:     ((paddles[i].theta + PADDLE_HALF_THETA_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + PADDLE_HALF_THETA_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].theta + PADDLE_HALF_THETA_OFFSET)
            // };
            // normal_inward_unit_vector[4 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 1234
            //     phi:       ((paddles[i].phi + PADDLE_HALF_PHI_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + PADDLE_HALF_PHI_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].phi + PADDLE_HALF_PHI_OFFSET), 
            //     theta:     ((paddles[i].theta + PADDLE_HALF_THETA_OFFSET) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + PADDLE_HALF_THETA_OFFSET - ANGLE_WIDTH'(360)) : (paddles[i].theta + PADDLE_HALF_THETA_OFFSET)
            // };
            // normal_inward_unit_vector[5 + i*6] = '{
            //     radius:    (1 << DIST_WIDTH - 1), // for face 1234
            //     phi:       ((paddles[i].phi + PADDLE_HALF_PHI_OFFSET + ANGLE_WIDTH'(180)) >= ANGLE_WIDTH'(360)) ? (paddles[i].phi + PADDLE_HALF_PHI_OFFSET + ANGLE_WIDTH'(180) - ANGLE_WIDTH'(360)) : (paddles[i].phi + PADDLE_HALF_PHI_OFFSET + ANGLE_WIDTH'(180)), 
            //     theta:     ((paddles[i].theta + PADDLE_HALF_THETA_OFFSET + ANGLE_WIDTH'(180)) >= ANGLE_WIDTH'(360)) ? (paddles[i].theta + PADDLE_HALF_THETA_OFFSET + ANGLE_WIDTH'(180) - ANGLE_WIDTH'(360)) : (paddles[i].theta + PADDLE_HALF_THETA_OFFSET + ANGLE_WIDTH'(180))
            // };