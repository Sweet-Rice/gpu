`timescale 1ns / 1ps

module regfile_tb import gpu_pkg::*; ();
    localparam int CYCLES  = 20000;
    localparam int WARP_AW = $clog2(WARPS);
    localparam int REG_W   = $clog2(REGS);

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic                       rd_valid = 0, uses_rs2 = 0, stall, op_valid, wr_en = 0;
    logic [WARP_AW-1:0]         rd_warp = 0, wr_warp = 0;
    logic [REG_W-1:0]           rs1 = 0, rs2 = 0, wr_reg = 0;
    logic [LANES-1:0]           wr_mask = 0;
    logic [LANES-1:0][XLEN-1:0] op_a, op_b, wr_data = 0;

    regfile dut (.*);

    logic [LANES-1:0][XLEN-1:0] model [WARPS][REGS];

    logic                       want_valid = 0, want_b = 0;
    logic [LANES-1:0][XLEN-1:0] want_op_a = 0, want_op_b = 0;

    int reads = 0, clashes = 0, errors = 0, stalled_for = 0;

    task automatic fail(string msg);
        errors++;
        if (errors <= 10) $display("MISMATCH at %0t: %s", $time, msg);
    endtask

    task automatic random_data();
        for (int l = 0; l < LANES; l++) wr_data[l] = $urandom;
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;

        for (int w = 0; w < WARPS; w++)
            for (int r = 0; r < REGS; r++) begin
                wr_en = 1; wr_warp = WARP_AW'(w); wr_reg = REG_W'(r); wr_mask = '1;
                random_data();
                model[w][r] = wr_data;
                @(negedge clk);
            end
        wr_en = 0;

        for (int c = 0; c < CYCLES; c++) begin
            @(posedge clk);
            #1;
            if (stalled_for == 0) begin    // otherwise hold the request still
                rd_valid = ($urandom_range(7) != 0);
                rd_warp  = WARP_AW'($urandom);
                rs1      = REG_W'($urandom);
                rs2      = REG_W'($urandom);
                uses_rs2 = 1'($urandom);
            end

            wr_en   = 1'($urandom);
            wr_warp = rd_warp + WARP_AW'($urandom_range(WARPS - 1, 1));
            wr_reg  = REG_W'($urandom);
            wr_mask = LANES'($urandom);
            random_data();

            @(negedge clk);
            if (op_valid !== want_valid)                    fail("op_valid is wrong");
            if (want_valid && op_a !== want_op_a)           fail("op_a is wrong");
            if (want_valid && want_b && op_b !== want_op_b) fail("op_b is wrong");

            if (stall !== (rd_valid && uses_rs2 && rs1[0] == rs2[0] && stalled_for == 0))
                fail("stall is wrong");

            want_valid = rd_valid && !stall;
            want_b     = uses_rs2;
            want_op_a  = model[rd_warp][rs1];
            want_op_b  = model[rd_warp][rs2];
            if (want_valid) reads++;
            if (stall) clashes++;
            stalled_for = stall ? stalled_for + 1 : 0;
            if (stalled_for > 1) $fatal(1, "FAIL regfile: stall never lets go");

            if (wr_en)
                for (int l = 0; l < LANES; l++)
                    if (wr_mask[l]) model[wr_warp][wr_reg][l] = wr_data[l];
        end

        if (errors == 0)
            $display("PASS regfile: %0d warps x %0d lanes, %0d reads, %0d clashes",
                     WARPS, LANES, reads, clashes);
        else
            $fatal(1, "FAIL regfile: %0d errors", errors);
        $finish;
    end
endmodule
