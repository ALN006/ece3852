module shading_calc
    import geometry_pkg::*;
    #(  parameter   int                         COLOR_WIDTH         = 4,
        parameter   int                         LOG_MAX_BRIGHTNESS  = 2*UNIT_SHIFT )(
        input       dot_t                       brightness,                             // higher = brighter -> -dot(light, normal)
        input       logic [COLOR_WIDTH - 1:0]   red, green, blue,
        output      logic [COLOR_WIDTH - 1:0]   shaded_red, shaded_green, shaded_blue   // scaled based on brightness
    );
    logic [ $bits(dot_t) : 0 ] positive_brightness;
    always_comb begin
        positive_brightness = brightness + (1 << LOG_MAX_BRIGHTNESS);
        shaded_red          = COLOR_WIDTH'((red      * positive_brightness) >> (LOG_MAX_BRIGHTNESS + 1));
        shaded_green        = COLOR_WIDTH'((green    * positive_brightness) >> (LOG_MAX_BRIGHTNESS + 1));
        shaded_blue         = COLOR_WIDTH'((blue     * positive_brightness) >> (LOG_MAX_BRIGHTNESS + 1));
    end
endmodule
