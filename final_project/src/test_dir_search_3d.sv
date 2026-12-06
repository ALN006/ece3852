// Self-checking testbench for dir_search_3d.
//
// Streams requests into the DUT every SPACING clock edges (like the lanes in ball_surface_brightness do),
// reads each request's (theta, phi) READ_EDGE edges after that request's own restart edge, and checks that
// the recovered unit vector points at the target to within TOL_DEG degrees.
//
// What it checks
//   1. Direction recovery over a sweep of 192 directions x 2 origins (one origin is nonzero).
//      Directions whose azimuth/polar angle lie outside the DUT's theta/phi search range are reported as INFO
//      unless STRICT_FULL_SPHERE = 1 (use that once the DUT handles the whole sphere).
//   2. (CHECK_HOLD = 1) The published pair stays unchanged until the next request's restart edge.
//
// Which READ_EDGE to use
//   - Designs that publish theta and phi together on restart (the "paired hold" design): READ_EDGE = SPACING
//     (the cycle after the next request's restart edge), CHECK_HOLD = 1.
//   - The earlier non-hold design: READ_EDGE = SPACING - 1 (the last cycle before the next restart), CHECK_HOLD = 0.
//   SPACING must be at least the search latency (16 gives a fully converged phi).
//
// Run with Verilator:
//   Build: verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -Wno-WIDTH --top-module tb_dir_search_3d
//          geometry_pkg.sv dir_search_2d.sv dir_search_3d.sv tb_dir_search_3d.sv
//          [+define+DUT_NAME=my_variant] [-GREAD_EDGE=15 -GCHECK_HOLD=0]
//   Run:   ./obj_dir/Vtb_dir_search_3d
// geometry_pkg.sv needs geometry_foundations.svh in the include path.

`timescale 1ns/1ps
`ifndef DUT_NAME
    `define DUT_NAME dir_search_3d
`endif

module test_dir_search_3d #(
    parameter int SPACING            = 16,   // clock edges between requests
    parameter int READ_EDGE          = 16,   // edges after a request's own restart edge at which its result is read
    parameter int CHECK_HOLD         = 1,    // 1: pair must also be unchanged until the next restart edge
    parameter int TOL_DEG            = 3,    // allowed direction error in degrees
    parameter int STRICT_FULL_SPHERE = 0,    // 1: directions outside the DUT's search range must pass too
    parameter int VERBOSE            = 0     // 1: print every request
);
    import geometry_pkg::*;

    // Search range the DUT is instantiated with (default = the module's current defaults)
    localparam angle_t THETA_LO = angle_t'(0);
    localparam angle_t THETA_HI = PI;
    localparam angle_t PHI_LO   = angle_t'(0);
    localparam angle_t PHI_HI   = PI;

    // ---------------------------------------------------------------- DUT
    logic        clk = 1'b0;
    always #5 clk = ~clk;

    cart_coord_t origin, destination;
    logic        restart;
    angle_t      theta, phi;

    `DUT_NAME #(
        .THETA_LOWER_BOUND(THETA_LO), .THETA_UPPER_BOUND(THETA_HI),
        .PHI_LOWER_BOUND(PHI_LO),     .PHI_UPPER_BOUND(PHI_HI)
    ) dut (
        .clk, .origin, .destination, .restart,
        .theta, .phi
    );

    // ---------------------------------------------------------------- test vectors
    localparam int N_AZ  = 24;   // azimuths 7.5, 22.5, ... 352.5 degrees (never exactly on a range boundary)
    localparam int N_POL = 8;    // polar angles 15, 35, ... 155 degrees (never exactly on a pole)
    localparam int N_ORG = 2;
    localparam int N     = N_AZ * N_POL * N_ORG;

    cart_coord_t req_origin [N];
    cart_coord_t req_dest   [N];
    cart_coord_t req_vec    [N];     // destination - origin (the direction being searched for)
    real         req_az     [N];     // degrees
    real         req_pol    [N];     // degrees
    bit          req_in_range [N];   // direction lies inside the DUT's theta/phi search range

    angle_t      first_theta [N];
    angle_t      first_phi   [N];

    // angle between target direction and the unit vector built from (th, ph), in degrees
    function automatic real err_deg(cart_coord_t tgt, angle_t th, angle_t ph);
        cart_coord_t f;
        real a0, a1, a2, b0, b1, b2, c;
        f  = polar_to_cart('{ radius: dist_t'(1024), theta: th, phi: ph });
        a0 = $itor(tgt.x); a1 = $itor(tgt.y); a2 = $itor(tgt.z);
        b0 = $itor(f.x);   b1 = $itor(f.y);   b2 = $itor(f.z);
        c  = (a0*b0 + a1*b1 + a2*b2) / ($sqrt(a0*a0 + a1*a1 + a2*a2) * $sqrt(b0*b0 + b1*b1 + b2*b2));
        if (c >  1.0) c =  1.0;
        if (c < -1.0) c = -1.0;
        return $acos(c) * 180.0 / 3.14159265358979;
    endfunction

    // ---------------------------------------------------------------- scoreboard
    int pass_in, fail_in, pass_out, fail_out, hold_fail;
    int printed;
    real worst_in;

    task automatic check_first(int k);
        real e;
        e = err_deg(req_vec[k], theta, phi);
        first_theta[k] = theta;
        first_phi[k]   = phi;
        if (VERBOSE != 0)
            $display("req %3d az=%6.1f pol=%6.1f in_range=%0d : got theta=%3d phi=%3d err=%5.2f deg",
                     k, req_az[k], req_pol[k], req_in_range[k], theta, phi, e);
        if (req_in_range[k] || STRICT_FULL_SPHERE != 0) begin
            if (e <= TOL_DEG) pass_in++;
            else begin
                fail_in++;
                if (printed < 10) begin
                    $display("FAIL req %0d: az=%0.1f pol=%0.1f -> theta=%0d phi=%0d, error %0.2f deg (tol %0d)",
                             k, req_az[k], req_pol[k], theta, phi, e, TOL_DEG);
                    printed++;
                end
            end
            if (req_in_range[k] && e > worst_in) worst_in = e;
        end else begin
            if (e <= TOL_DEG) pass_out++; else fail_out++;
        end
    endtask

    task automatic check_hold(int k);
        if (theta !== first_theta[k] || phi !== first_phi[k]) begin
            hold_fail++;
            if (printed < 10) begin
                $display("FAIL req %0d: pair not held until next restart: read %0d/%0d, now %0d/%0d",
                         k, first_theta[k], first_phi[k], theta, phi);
                printed++;
            end
        end
    endtask

    // ---------------------------------------------------------------- stimulus
    initial begin : build_vectors
        cart_coord_t org [N_ORG];
        cart_coord_t v;
        angle_t      th, ph;
        int          k;
        org[0] = '{ x: 0,   y: 0,   z: 0  };
        org[1] = '{ x: 100, y: -50, z: 30 };
        k = 0;
        for (int o = 0; o < N_ORG; o++)
            for (int a = 0; a < N_AZ; a++)
                for (int p = 0; p < N_POL; p++) begin
                    th = angle_t'($rtoi((7.5 + 15.0 * a) * 256.0 / 360.0 + 0.5));
                    ph = angle_t'($rtoi((15.0 + 20.0 * p) * 256.0 / 360.0 + 0.5));
                    v  = polar_to_cart('{ radius: dist_t'(1000), theta: th, phi: ph });
                    req_origin[k] = org[o];
                    req_vec[k]    = v;
                    req_dest[k]   = trunc_add(org[o], v);
                    req_az[k]     = $itor(th) * 360.0 / 256.0;
                    req_pol[k]    = $itor(ph) * 360.0 / 256.0;
                    req_in_range[k] = (req_az[k]  >= $itor(THETA_LO) * 360.0 / 256.0 - 0.5)
                                   && (req_az[k]  <= $itor(THETA_HI) * 360.0 / 256.0 + 0.5)
                                   && (req_pol[k] >= $itor(PHI_LO)   * 360.0 / 256.0 - 0.5)
                                   && (req_pol[k] <= $itor(PHI_HI)   * 360.0 / 256.0 + 0.5);
                    k++;
                end
    end

    initial begin : run
        int hold_edge, kk;
        pass_in = 0; fail_in = 0; pass_out = 0; fail_out = 0; hold_fail = 0; printed = 0; worst_in = 0.0;
        origin = '{ x: 0, y: 0, z: 0 }; destination = '{ x: 0, y: 0, z: 0 }; restart = 1'b0;
        hold_edge = READ_EDGE + SPACING - 1;     // last edge before the pair is replaced
        #1;                                      // let build_vectors finish
        repeat (4) @(posedge clk);

        for (int g = 0; g < (N + 3) * SPACING + hold_edge + 2; g++) begin
            kk      = g / SPACING;
            restart = ((g % SPACING) == 0) && (kk < N);
            if (restart) begin
                origin      = req_origin[kk];
                destination = req_dest[kk];
            end
            @(posedge clk); #1;

            if (g >= READ_EDGE && ((g - READ_EDGE) % SPACING) == 0) begin
                kk = (g - READ_EDGE) / SPACING;
                if (kk < N) check_first(kk);
            end
            if (CHECK_HOLD != 0 && g >= hold_edge && ((g - hold_edge) % SPACING) == 0) begin
                kk = (g - hold_edge) / SPACING;
                if (kk < N) check_hold(kk);
            end
        end

        $display("");
        $display("directions checked (%s) : %0d pass, %0d fail (worst in-range error %0.2f deg, tol %0d)",
                 (STRICT_FULL_SPHERE != 0) ? "whole sphere" : "inside the DUT's search range",
                 pass_in, fail_in, worst_in, TOL_DEG);
        if (STRICT_FULL_SPHERE == 0)
            $display("INFO directions outside the search range : %0d recovered, %0d not (not counted)", pass_out, fail_out);
        if (CHECK_HOLD != 0)
            $display("pair held until next restart             : %0d violations", hold_fail);

        if (fail_in != 0 || hold_fail != 0) $fatal(1, "TEST FAILED");
        else                                $display("TEST PASSED");
        $finish;
    end
endmodule