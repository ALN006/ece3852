module test_trig
    import geometry_pkg::*;
    (   input   logic               clk,
        input   logic [ 15  : 0 ]   sw,
        input   logic		        reset, 
	    input   logic 		        run,       // btn 0
        output  logic [ 7   : 0 ]   hex_seg_a,
        output  logic [ 3   : 0 ]   hex_grid_a,
	    output  logic [ 7   : 0 ]   hex_seg_b,
	    output  logic [ 3   : 0 ]   hex_grid_b,
        output  logic [ 15  : 0 ]   led
    );
    logic locked;
    logic clk_25MHz, clk_125MHz;
    clk_wiz_0 clk_wiz (
        .reset,
        .clk_in1(clk),

        .locked,
        .clk_out1(clk_25MHz), .clk_out2(clk_125MHz)
    ); 
	hex_driver hex_a (
		.clk		(clk),
		.reset		(reset_s),
		.in			({sw[15:12], test_distance[11:8], test_distance[7:4], test_distance[3:0]}),

		.hex_seg	(hex_seg_a),
		.hex_grid	(hex_grid_a)
	);
	hex_driver hex_b (
		.clk		(clk),
		.reset		(reset_s),
		.in			({out[15:12], out[11:8], out[7:4], out[3:0]}),

		.hex_seg	(hex_seg_b),
		.hex_grid	(hex_grid_b)
	);
    sync_debounce button_sync [1:0] (
	   .clk    (clk),
	   
	   .d      ({reset, run}),
	   .q      ({reset_s, run_s})
	);
    logic [ 15 : 0 ] out;
    angle_t test_angles[2];
    dist_t  test_distance;
    logic prev_run_s;
    always_ff @( posedge clk_25MHz ) begin
        prev_run_s <= run_s;
        test_distance   <= ((run_s & ~prev_run_s) && (sw[12] == 1'b1)) ? sw[11:0] : test_distance;
        test_angles[0]  <= ((run_s & ~prev_run_s) && (sw[12] == 1'b0)) ? sw[7:0] : test_angles[0];
        test_angles[1]  <= ((run_s & ~prev_run_s) && (sw[12] == 1'b0)) ? test_angles[0] : test_angles[1];
        case(sw[15:13])
            3'b000: out <= { 4'hF, sin(sw[7:0]) };
            3'b001: out <= { 4'hF, cos(sw[7:0]) };
            3'b010: out <= { 4'hF, sinp( .angle(sw[7:0]), .distance(test_distance))};
            3'b011: out <= { 4'hF, cosp( .angle(sw[7:0]), .distance(test_distance))};
            3'b100: out <= { 4'hF, polar_to_cart('{ radius: test_distance, theta: test_angles[1], phi: test_angles[0] })};
            default: out <= 16'hAAAA;
        endcase
    end

    assign led = { test_angles[1], test_angles[0] };
endmodule
