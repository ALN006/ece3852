// TODO: get to work nick, you got this
module paddle_surface_brightness ();
    cart_coord_t origin;
    cart_coord_t surface_point [(PADDLE_COUNT*6)-1:0];
    polar_coord_t polar_normal_inward_unit_vector [(PADDLE_COUNT*6)-1:0];
    cart_coord_t cart_normal_inward_unit_vector [(PADDLE_COUNT*6)-1:0];
    cart_coord_t cart_light_unit_vector [0:(PADDLE_COUNT*6)-1];
    
    cart_coord_t paddle_unit_vectors [(PADDLE_COUNT)*6-1:0];
    
    polar_coord_t polar_light_unit_vector [0:(PADDLE_COUNT*6)-1];

    always_comb begin
        origin = '{ // TODO: check that this indeed fixes the syntax, decide if we want the light origin to be assignable elsewhere
            x:  0, 
            y:  0, 
            z:  20
        };   // TODO: FIX: at minimum this is a sysntax error
        // comment names for each surface point derived from the vertices which enclose it
        for (int i = 0; i < PADDLE_COUNT; i++) begin
            surface_point[0 + i*6] = polar_to_cart({paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET, paddles[i].phi + PADDLE_HALF_PHI_OFFSET, paddles[i].theta}); // for face 1357
            surface_point[1 + i*6] = polar_to_cart({paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET, paddles[i].phi, paddles[i].theta + PADDLE_HALF_THETA_OFFSET}); // for face 1256
            surface_point[2 + i*6] = polar_to_cart({paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET, paddles[i].phi + PADDLE_HALF_PHI_OFFSET, paddles[i].theta + PADDLE_THETA_OFFSET}); // for face 2468
            surface_point[3 + i*6] = polar_to_cart({paddles[i].radius + PADDLE_HALF_RADIUS_OFFSET, paddles[i].phi + PADDLE_PHI_OFFSET, paddles[i].theta + PADDLE_HALF_THETA_OFFSET}); // for face 3478
            surface_point[4 + i*6] = polar_to_cart({paddles[i].radius, paddles[i].phi + PADDLE_HALF_PHI_OFFSET, paddles[i].theta + PADDLE_HALF_THETA_OFFSET}); // for face 1234
            surface_point[5 + i*6] = polar_to_cart({paddles[i].radius + PADDLE_RADIUS_OFFSET, paddles[i].phi + PADDLE_HALF_PHI_OFFSET, paddles[i].theta + PADDLE_HALF_THETA_OFFSET}); // for face 5678
        end
        for (int i = 0; i < PADDLE_COUNT * 6; i++) begin
            polar_light_unit_vector[i] = '{
                radius:     1'b1 << UNIT_SHIFT;
                theta:      light_theta[i];
                phi:        light_phi[i];
            };
            cart_light_unit_vector[i] = polar_to_cart(polar_light_unit_vector[i]);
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
            paddle_surface_normals #(

            ) normal_calcs (
                .paddle_top_right(paddles[i]),
                
                
                .inward_normals,
                .side_normals
            );
            
        end
        for (genvar i = 0; i < (6 << $clog2(PADDLE_COUNT)); i++) begin : face_vector_calcs

            dir_search_3d #(

            ) face_calcs (
                .clk,
                .origin,
                .destination(surface_point[i]),
                .reset,

                .theta(light_theta[i]),
                .phi(light_phi[i])
            );

            shading_calc #(
                .COLOR_WIDTH
            ) shading_calcs ( // TODO: adapt this to be compatible with the paddle_surface normals version. Need to rearrange the order of some things due to that "v" point being the top right, not top left
                .light_unit_vector(cart_light_unit_vector[i]),
                .normal_unit_vector(cart_normal_inward_unit_vector[i]),
                .red(4'hF), .green(4'hF), .blue(4'hF), // TODO: decide if we want to control paddle color. Setting to grayscale for now

                .shaded_red(shaded_red[i]), .shaded_green(shaded_green[i]), .shaded_blue(shaded_blue[i])
            );
        end 
    endgenerate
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