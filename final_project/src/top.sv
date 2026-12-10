module top
    import geometry_pkg::*;
    #(  localparam  int                     PADDLE_COUNT                        = 2 )(   
        input       logic                   clk,
        input       logic                   reset,
        input       logic [ 6   - 1 : 0 ]   buttons [ 0 : PADDLE_COUNT  - 1 ], 
        output      logic                   hdmi_tmds_clk_n,
        output      logic                   hdmi_tmds_clk_p,
        output      logic [ 2       : 0 ]   hdmi_tmds_data_n,
        output      logic [ 2       : 0 ]   hdmi_tmds_data_p,
        output      logic [ 7       : 0 ]   hex_seg_left,
	    output      logic [ 3       : 0 ]   hex_grid_left,
	    output      logic [ 7       : 0 ]   hex_seg_right,
	    output      logic [ 3       : 0 ]   hex_grid_right,
        output      logic [ 15      : 0 ]   led
    ); 
    always_comb for ( int paddle = 0; paddle < PADDLE_COUNT; paddle++ ) begin 
            for ( int button = 0;  button < 6; button++ ) begin 
                led[ paddle * 6 + button ] = buttons[paddle][button];
            end
        end 
    logic locked;
    logic clk_10Mhz, clk_25MHz, clk_125MHz;
    clk_wiz_0 clk_wiz (
        .reset,
        .clk_in1(clk),

        .locked,
        .clk_out1(clk_25MHz), .clk_out2(clk_125MHz)
    ); 
    logic hsync, vsync, vde;
    logic [9:0] drawX, drawY;
    vga_controller vga (
        .pixel_clk(clk_25MHz),
        .reset_a(reset),
        .hs(hsync),
        .vs(vsync),
        .active_nblank(vde),
        
        .drawX(drawX), .drawY(drawY)
    );  
    //Real Digital VGA to HDMI converter
    hdmi_tx_0 vga_to_hdmi (
        //Clocking and Reset
        .pix_clk(clk_25MHz),
        .pix_clkx5(clk_125MHz),
        .pix_clk_locked(locked),
        .rst(reset),
        //Color and Sync Signals
        .red(red),
        .green(green),
        .blue(blue),
        .hsync(hsync),
        .vsync(vsync),
        .vde(vde),
        
        //aux Data (unused)
        .aux0_din(4'b0),
        .aux1_din(4'b0),
        .aux2_din(4'b0),
        .ade(1'b0),
        
        //Differential outputs
        .TMDS_CLK_P(hdmi_tmds_clk_p),          
        .TMDS_CLK_N(hdmi_tmds_clk_n),          
        .TMDS_DATA_P(hdmi_tmds_data_p),         
        .TMDS_DATA_N(hdmi_tmds_data_n)          
    );
    logic [3:0] red, green, blue;
    logic [15:0] scores [0:1];
    logic paddle_surface_hit, ball_surface_hit;
    our_logic #(
        .COLOR_WIDTH(4),
        .LOG_EYE_DISTANCE(10),
        .LOG_MAX_BRIGHTNESS_SQRT(UNIT_SHIFT),
        .LIGHT_ORIGIN('{ x: 0, y: 0, z: -400}),
        .MAX_DRAW('{ x: 799, y: 524}),
        .PADDLE_COUNT(PADDLE_COUNT),
        .PADDLE_RED('1), .PADDLE_GREEN('1), .PADDLE_BLUE('1),
        .BALL_RED('1), .BALL_GREEN('1), .BALL_BLUE('1),
        .BALL_AT_RESTART('{ center: '{ x: 0, y: 0, z: 0}, radius: 25}), .PADDLE_AT_RESTART('{ radius: 200, theta: 0, phi: 0}),
        .BALL_RESTART_VELOCITY('{ x: 1, y: 1, z: 2})
    ) game_logic (
        .pix_clk(clk_25MHz),
        .reset,
        .draw('{ x: drawX, y: drawY}),
        .buttons, // TODO: set up the structure to pull these from MicroBlaze GPIOs akin to Lab 6

        .red, .green, .blue,
        .scores,
        .paddle_surface_hit, .ball_surface_hit
    );
    assign led[15] = paddle_surface_hit;
    assign led[14] = ball_surface_hit;

    hex_driver left (
		.clk, .reset,
		.in         ({scores[0][15:12], scores[0][11:8], scores[0][7:4], scores[0][3:0]}),

		.hex_seg    (hex_seg_left),
		.hex_grid   (hex_grid_left)
	);
    hex_driver right (
		.clk, .reset,
		.in         ({scores[1][15:12], scores[1][11:8], scores[1][7:4], scores[1][3:0]}),

		.hex_seg    (hex_seg_right),
		.hex_grid   (hex_grid_right)
	);
endmodule
