module test_sin 
    import geometry_pkg::*;
    (   input   logic               clk,
        input   logic [ 15  : 0 ]   sw,
        input   logic		        reset, 
	    input   logic 		        run,       // btn 0
        output  logic 		        sign_led,
        output  logic [ 7   : 0 ]   hex_seg_a,
        output  logic [ 3   : 0 ]   hex_grid_a,
	    output  logic [ 7   : 0 ]   hex_seg_b,
	    output  logic [ 3   : 0 ]   hex_grid_b
    );
    assign sign_led = run;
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
    logic [ 15 : 0 ] out;
    dist_t test_distance;
    always_ff @( posedge clk_25MHz ) begin
        test_distance <= (run == 1'b1) ? sw[11:0] : test_distance;
        case(sw[15:14])
            2'b00:      out <= { 4'hF, sin(sw[7:0]) };
            2'b01:      out <= { 4'hF, cos(sw[7:0]) };
            2'b10:      out <= { 4'hF, sinp( .angle(sw[7:0]), .distance(test_distance))};
            2'b11:      out <= { 4'hF, cosp( .angle(sw[7:0]), .distance(test_distance))};
        endcase
    end
endmodule
