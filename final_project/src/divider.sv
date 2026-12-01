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
    logic signed [INPUT_WIDTH-1:0] adjustable_dividend; // I feel like directly modifying an input signal is probably bad practice?
    logic running; // track whether the system is running to prevent false starts
    logic dividend_sign; 
    assign dividend_sign = ~dividend[INPUT_WIDTH-1]; // 1 if positive
    logic pos_quotient;
    assign pos_quotient = dividend_sign ^ (~divisor[INPUT_WIDTH-1]); // 1 if positive

    always_ff @(posedge clk) begin
        if (reset) begin
            {done, adjustable_dividend, running, quotient} <= '0;
        end else begin
            last_req <= req;
            if (req & ~last_req) begin
                adjustable_dividend <= dividend;
                {done, quotient} <= '0;
                running <= 1'b1;
            end
            if ((((adjustable_dividend > 0) & dividend_sign) | ((adjustable_dividend < 0) & (~dividend_sign))) & running) begin
                if (pos_quotient) begin // subtract pos from pos or neg from neg, else add neg to pos or pos to neg
                    adjustable_dividend <= adjustable_dividend - divisor;
                    quotient <= quotient + 1;
                end else begin
                    adjustable_dividend <= adjustable_dividend + divisor;
                    quotient <= quotient - 1;
                end // the > evaluates to a single bit true/false and everything else is 1-bit logic, so we use bitwise operators
            end else begin
                done <= 1'b1;
                running <= 1'b0;
            end
        end
    end
endmodule