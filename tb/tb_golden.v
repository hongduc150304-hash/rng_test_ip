// tb_golden.v - So RTL voi mo hinh P-value (scripts/golden.py), bit_valid = 1 lien tuc
`timescale 1ns/1ps
module tb_golden;
    parameter NB = 4000;
    reg clk = 0, rst_n = 0, d = 0, vld = 0, al = 0;
    always #5 clk = ~clk;
    wire rv, m, r, l;
    wire [10:0] S, V, mx;
    wire [7:0] v0, v1, v2, v3;
    rng_test_ip dut (.clk(clk), .rst_n(rst_n), .bit_in(d), .bit_valid(vld), .alpha_sel(al),
        .alarm_clr(1'b0), .result_valid(rv), .mono_pass(m), .runs_pass(r), .lrun_pass(l),
        .ones_cnt(S), .runs_cnt(V), .max_run(mx), .v0(v0), .v1(v1), .v2(v2), .v3(v3),
        .rep_fail(), .alarm(), .block_cnt(), .fail_cnt());

    reg [1023:0] mem [0:NB-1];
    integer e [0:NB*11-1];
    integer f, i, j, k, c, err, x;
    initial begin
        $readmemh("golden_bits.hex", mem);
        f = $fopen("golden_exp.txt", "r");
        for (x = 0; x < NB*11; x = x + 1) c = $fscanf(f, "%d", e[x]);
        $fclose(f);
        repeat (4) @(negedge clk);
        rst_n = 1;
        for (i = 0; i < NB; i = i + 1)
            for (j = 0; j < 1024; j = j + 1) begin
                @(negedge clk);
                vld = 1; d = mem[i][1023-j];
                if (j == 500) al = e[i*11];     // alpha cua khoi i, doi giua khoi
            end
        @(negedge clk) vld = 0;
        repeat (100) @(negedge clk);
        $display("GOLDEN: %0d khoi, %0d khoi sai lech -> %s", k, err,
                 (k == NB && err == 0) ? "PASS" : "FAIL");
        $finish;
    end
    initial begin k = 0; err = 0; end
    always @(negedge clk) if (rv) begin
        if (S != e[k*11+1] || V != e[k*11+2] || v0 != e[k*11+3] || v1 != e[k*11+4] ||
            v2 != e[k*11+5] || v3 != e[k*11+6] || mx != e[k*11+7] ||
            m != e[k*11+8] || r != e[k*11+9] || l != e[k*11+10]) begin
            err = err + 1;
            if (err < 6) $display("Sai khoi %0d", k);
        end
        k = k + 1;
    end
endmodule
