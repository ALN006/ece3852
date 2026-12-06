module divider #(
    parameter int INPUT_WIDTH = 10
)(
    input logic signed [INPUT_WIDTH-1:0] dividend,
    input logic signed [INPUT_WIDTH-1:0] divisor,
    input logic clk,
    input logic req,
    input logic reset,
    output logic signed [INPUT_WIDTH-1:0] quotient,
    output logic done
);

    // 1 for positive, 0 for negative
    logic last_req;
    logic signed [INPUT_WIDTH-1:0] dividend_register;
    logic signed [INPUT_WIDTH-1:0] divisor_register;
    logic running; // track whether the system is running to prevent false starts
    logic dividend_sign; 
    logic divisor_sign;
    logic [3:0] count_cycles;
    always_ff @(posedge clk) begin
        if (reset) begin
            {done, dividend_register, divisor_register, running, quotient, dividend_sign, divisor_sign, last_req, count_cycles} <= '0;
        end else begin
            last_req <= req;
            if (req & ~last_req) begin
                dividend_register <= dividend;
                divisor_register <= divisor;
                dividend_sign <= ~dividend[INPUT_WIDTH-1]; // 1 if positive
                divisor_sign <= ~divisor[INPUT_WIDTH-1];
                {done, quotient, count_cycles} <= '0;
                {running} <= '1;
            end else begin
                count_cycles <= count_cycles + 1;
                if (running) begin
                    if ((divisor_register == '0)) begin
                        {quotient, running} <= '0;
                        done <= 1'b1;
                    end else if (((dividend_register - divisor_register) >= 0) && dividend_sign && divisor_sign) begin
                        dividend_register <= dividend_register - divisor_register;
                        quotient <= quotient + 1;
                    end else if (((dividend_register + divisor_register) <= 0) && (~dividend_sign) && divisor_sign) begin
                        dividend_register <= dividend_register + divisor_register;
                        quotient <= quotient - 1;
                    end else if (((dividend_register + divisor_register) >= 0) && dividend_sign && (~divisor_sign)) begin
                        dividend_register <= dividend_register + divisor_register;
                        quotient <= quotient - 1;
                    end else if (((dividend_register - divisor_register) <= 0) && (~dividend_sign) && (~divisor_sign)) begin
                        dividend_register <= dividend_register - divisor_register;
                        quotient <= quotient + 1;
                    end else if (count_cycles >= INPUT_WIDTH) begin
                        done <= 1'b1;
                        running <= 1'b0;
                    end 
                end
            end
        end
    end
endmodule