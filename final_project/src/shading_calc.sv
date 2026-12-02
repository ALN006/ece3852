// COMMON ASSUMPTION: light is primarily incident from a point source but when accounting for reflected light of off other surfaces, 
// the brightness of any surface is aproximately proporional to the dot product of unit light vector from source and surface normal
module shading_calc
    import geometry_pkg::*;
    #(  parameter   int                         COLOR_WIDTH         = 4,
        parameter   int                         LOG_MAX_BRIGHTNESS  = 2*UNIT_SHIFT )(
        input       dot_t                       brightness,                             // higher = brighter -> -dot(light, normal)
        input       logic [COLOR_WIDTH - 1:0]   red, green, blue,
        output      logic [COLOR_WIDTH - 1:0]   shaded_red, shaded_green, shaded_blue   // scaled based on brightness
    );
    localparam int PB_WIDTH      = LOG_MAX_BRIGHTNESS + 2;    
    localparam int PRODUCT_WIDTH = COLOR_WIDTH + PB_WIDTH;
    localparam dot_t ONE         = dot_t'(1 << LOG_MAX_BRIGHTNESS);

    logic   [ PB_WIDTH      -1 : 0 ]    positive_brightness;
    logic   [ PRODUCT_WIDTH -1 : 0 ]    red_product, green_product, blue_product;

    always_comb begin
        if (brightness <= -ONE) begin   // for safety against rounding errors
            positive_brightness = '0;
        end else if (brightness >= ONE) begin 
            positive_brightness = PB_WIDTH'(1) << (LOG_MAX_BRIGHTNESS + 1);
        end else begin
            positive_brightness = PB_WIDTH'(brightness + ONE);
        end

        red_product     = red * positive_brightness;
        green_product   = green * positive_brightness;
        blue_product    = blue  * positive_brightness;

        shaded_red      = COLOR_WIDTH'(red_product   >> (LOG_MAX_BRIGHTNESS + 1));
        shaded_green    = COLOR_WIDTH'(green_product >> (LOG_MAX_BRIGHTNESS + 1));
        shaded_blue     = COLOR_WIDTH'(blue_product  >> (LOG_MAX_BRIGHTNESS + 1));
    end
endmodule
