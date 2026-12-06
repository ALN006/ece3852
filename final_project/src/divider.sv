// DISCLAIMER: this file is fully developed using Claude

// -----------------------------------------------------------------------------
// divider.sv : Iterative restoring divider, unsigned or signed (two's complement)
//
//  * Latency   : exactly WIDTH clock cycles from the edge that accepts `start`
//                to the edge after which `done` is high (same for both modes).
//  * Throughput: one division at a time (start is ignored while busy).
//  * Algorithm : sign-magnitude wrapper around a shift-subtract (restoring)
//                core, one quotient bit per clock. At `start`, operands are
//                converted to magnitudes (if is_signed) and the first iteration
//                runs on that same edge, so no cycle is spent loading.
//                The sign correction is applied combinationally on the outputs
//                from registered sign flags, so it costs no extra cycle.
//
//  Timeline (WIDTH = N):
//     edge 1      : start sampled, iteration 1 performed, busy <= 1
//     edge 2..N   : iterations 2..N
//     after edge N: done = 1 (one-cycle pulse), busy = 0,
//                   quotient / remainder valid and held until next start.
//
//  Signed semantics (is_signed = 1):
//     * quotient truncates toward zero; remainder takes the sign of the dividend
//       so that  dividend == quotient*divisor + remainder.
//     * Overflow (MOST_NEGATIVE / -1): quotient = MOST_NEGATIVE, remainder = 0.
//  Divide-by-zero (both modes): div_by_zero pulses with done,
//     quotient = all ones (-1 when signed), remainder = dividend.
//     (Both overflow and divide-by-zero follow the RISC-V convention.)
//
//  is_signed is sampled together with start; it may change afterwards.
// -----------------------------------------------------------------------------
module divider #(
    parameter int INPUT_WIDTH = 10
) (
    input  logic             clk,
    input  logic             rst_n,        // active-low synchronous reset
    input  logic             req,        // pulse to begin (ignored if busy)
    input  logic             is_signed,    // 1: operands are two's complement
    input  logic [INPUT_WIDTH-1:0] dividend,
    input  logic [INPUT_WIDTH-1:0] divisor,
    output logic             busy,
    output logic             done,         // 1-cycle pulse when result is valid
    output logic             div_by_zero,  // valid with done
    output logic [INPUT_WIDTH-1:0] quotient,
    output logic [INPUT_WIDTH-1:0] remainder
);
 
    localparam int CNT_W = $clog2(INPUT_WIDTH) + 1;
 
    logic [INPUT_WIDTH-1:0] divisor_q;   // latched divisor magnitude
    logic [INPUT_WIDTH-1:0] quot_q;      // dividend magnitude shifts out the top, quotient magnitude shifts in
    logic [INPUT_WIDTH-1:0] rem_q;       // partial / final remainder magnitude
    logic [CNT_W-1:0] remaining;   // iterations left after the one in progress
    logic             neg_quot_q;  // quotient must be negated (signs differ)
    logic             neg_rem_q;   // remainder must be negated (dividend negative)
 
    wire accept = req && !busy;
 
    // ---- Operand magnitudes (used only on the accepting edge) ---------------
    wire              a_neg   = is_signed && dividend[INPUT_WIDTH-1];
    wire              b_neg   = is_signed && divisor[INPUT_WIDTH-1];
    wire [INPUT_WIDTH-1:0]  a_mag   = a_neg ? (-dividend) : dividend;   // -MIN == MIN, which is
    wire [INPUT_WIDTH-1:0]  b_mag   = b_neg ? (-divisor)  : divisor;    // correct as an unsigned magnitude
 
    // ---- One long-division step (combinational) -----------------------------
    logic [INPUT_WIDTH-1:0] src_div, src_quot, src_rem;
    logic [INPUT_WIDTH:0]   trial;       // one extra bit: {rem, next dividend bit}
    logic             ge;
    logic [INPUT_WIDTH-1:0] next_rem, next_quot;
 
    always_comb begin
        src_div  = accept ? b_mag : divisor_q;
        src_quot = accept ? a_mag : quot_q;
        src_rem  = accept ? '0    : rem_q;
 
        trial    = {src_rem, src_quot[INPUT_WIDTH-1]};
        ge       = (trial >= {1'b0, src_div});
 
        next_rem  = ge ? INPUT_WIDTH'(trial - {1'b0, src_div}) : INPUT_WIDTH'(trial);
        next_quot = (src_quot << 1) | INPUT_WIDTH'(ge);
    end
 
    // ---- Control / datapath registers --------------------------------------
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            busy        <= 1'b0;
            done        <= 1'b0;
            div_by_zero <= 1'b0;
            divisor_q   <= '0;
            quot_q      <= '0;
            rem_q       <= '0;
            remaining   <= '0;
            neg_quot_q  <= 1'b0;
            neg_rem_q   <= 1'b0;
        end else begin
            done        <= 1'b0;
            div_by_zero <= 1'b0;
 
            if (accept || busy) begin
                divisor_q <= src_div;
                quot_q    <= next_quot;
                rem_q     <= next_rem;
            end
 
            if (accept) begin
                neg_quot_q <= a_neg ^ b_neg;
                neg_rem_q  <= a_neg;
                if (INPUT_WIDTH == 1) begin            // single iteration: finish now
                    done        <= 1'b1;
                    div_by_zero <= (divisor == '0);
                end else begin
                    busy      <= 1'b1;
                    remaining <= CNT_W'(INPUT_WIDTH - 1);
                end
            end else if (busy) begin
                remaining <= remaining - 1'b1;
                if (remaining == 1) begin        // this was the last iteration
                    busy        <= 1'b0;
                    done        <= 1'b1;
                    div_by_zero <= (divisor_q == '0);
                end
            end
        end
    end
 
    // ---- Sign correction on the outputs -------------------------------------
    // Divide-by-zero keeps the all-ones quotient (not negated); the remainder
    // is the magnitude of the dividend, re-signed back to the original dividend.
    wire divz = (divisor_q == '0);
 
    assign quotient  = (neg_quot_q && !divz) ? (-quot_q) : quot_q;
    assign remainder = neg_rem_q ? (-rem_q) : rem_q;
 
endmodule