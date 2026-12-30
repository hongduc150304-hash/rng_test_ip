// tb_rng_test_ip.v - Testbench tu kiem tra, 9 kich ban, khong can tep ngoai
`timescale 1ns/1ps
module tb_rng_test_ip;
    reg clk = 0, rst_n = 0, d = 0, vld = 0, clr = 0;
    always #5 clk = ~clk;

    // ---------- DUT chinh: n = 1024 ----------
    wire rv, m, r, l, rep, alarm;
    wire [10:0] S, V, mx;
    wire [7:0] v0, v1, v2, v3;
    wire [15:0] bc, fc;
    rng_test_ip dut (.clk(clk), .rst_n(rst_n), .bit_in(d), .bit_valid(vld), .alpha_sel(1'b0),
        .alarm_clr(clr), .result_valid(rv), .mono_pass(m), .runs_pass(r), .lrun_pass(l),
        .ones_cnt(S), .runs_cnt(V), .max_run(mx), .v0(v0), .v1(v1), .v2(v2), .v3(v3),
        .rep_fail(rep), .alarm(alarm), .block_cnt(bc), .fail_cnt(fc));

    // ---------- DUT phu: n = 128, chay vi du cua NIST ----------
    reg d7 = 0, vld7 = 0;
    wire rv7, m7, r7, l7;
    wire [7:0] S7, V7, mx7;
    wire [4:0] a0, a1, a2, a3;
    rng_test_ip #(.LOG2N(7), .T_PRE(46),
        .T_MONO_A(29), .K_RUNS_A(14921), .T_LRUN_A(36'd1792073),
        .T_MONO_B(37), .K_RUNS_B(19061), .T_LRUN_B(36'd2114600)) dut7 (
        .clk(clk), .rst_n(rst_n), .bit_in(d7), .bit_valid(vld7), .alpha_sel(1'b0),
        .alarm_clr(1'b0), .result_valid(rv7), .mono_pass(m7), .runs_pass(r7), .lrun_pass(l7),
        .ones_cnt(S7), .runs_cnt(V7), .max_run(mx7), .v0(a0), .v1(a1), .v2(a2), .v3(a3),
        .rep_fail(), .alarm(), .block_cnt(), .fail_cnt());
    localparam [127:0] NIST =
        128'b11001100000101010110110001001100111000000000001001001101010100010001001111010110100000001101011111001100111001101101100010110010;

    integer ok = 0, bad = 0, i, t0, sc, rep_at;
    reg [31:0] x;
    task check(input cond, input [8*56-1:0] name);
        if (cond) begin ok = ok + 1; $display("  [ OK ] %0s", name); end
        else      begin bad = bad + 1; $display("  [FAIL] %0s", name); end
    endtask
    task reset; begin
        @(negedge clk) rst_n = 0; vld = 0; clr = 0; repeat (3) @(negedge clk); rst_n = 1;
    end endtask
    task bitw(input b); begin @(negedge clk) d = b; vld = 1; end endtask
    task settle; begin @(negedge clk) vld = 0; repeat (60) @(negedge clk); end endtask
    task xs; begin x = x ^ (x << 13); x = x ^ (x >> 17); x = x ^ (x << 5); end endtask
    // kind 0: ngau nhien, 1: P(1)=5/8, 2: tuong quan 5/8, 3: 0011, 4: 0101
    task block(input integer kind, input integer n);
        for (i = 0; i < n; i = i + 1) begin
            xs;
            case (kind)
                0: bitw(x[31]);
                1: bitw(x[31:29] < 5);
                2: bitw((x[31:29] < 5) ? d : ~d);
                3: bitw(i[1]);
                default: bitw(i[0]);
            endcase
        end
    endtask

    initial begin
`ifdef DUMP
        $dumpfile("wave.vcd"); $dumpvars(0, tb_rng_test_ip);
`endif
        x = 32'h1ACFFC1D;
        $display("KB1: vi du SP 800-22 muc 2.4.8 (n=128)"); sc = 1;
        reset;
        for (i = 0; i < 128; i = i + 1) begin @(negedge clk) d7 = NIST[127-i]; vld7 = 1; end
        @(negedge clk) vld7 = 0;
        repeat (60) @(negedge clk);
        check(a0==4 && a1==9 && a2==3 && a3==0, "v = (4, 9, 3, 0) nhu tai lieu NIST");
        check(m7 && r7 && l7, "ca 3 bai dat (P longest = 0,1806)");

        $display("KB2: khoi ngau nhien tot"); sc = 2;
        reset; block(0, 1024);
        @(negedge clk) vld = 0; t0 = 0;
        while (!rv) begin @(negedge clk) t0 = t0 + 1; end
        $display("  S=%0d V=%0d v=(%0d,%0d,%0d,%0d) max_run=%0d, tre %0d chu ky", S, V, v0, v1, v2, v3, mx, t0);
        check(m && r && l, "ca 3 bai dat");
        check(v0+v1+v2+v3 == 128, "tong v_i = 128 doan");
        check(t0 < 128, "ra ket qua truoc khi khoi ngan nhat (128) ket thuc");

        $display("KB3: nguon lech P(1)=5/8"); sc = 3;
        reset; block(1, 1024); settle;
        $display("  S=%0d V=%0d", S, V);
        check(!m, "monobit truot");

        $display("KB4: nguon tuong quan P(lap)=5/8"); sc = 4;
        reset; block(2, 1024); settle;
        $display("  S=%0d V=%0d", S, V);
        check(!r, "runs truot");

        $display("KB5: tuan hoan 0011"); sc = 5;
        reset; block(3, 1024); settle;
        $display("  S=%0d V=%0d v=(%0d,%0d,%0d,%0d)", S, V, v0, v1, v2, v3);
        check(m && r && !l, "chi longest run truot");
        check(S==512 && V==512 && v1==128, "S=512, V=512, v1=128");

        $display("KB6: xen ke 0101"); sc = 6;
        reset; block(4, 1024); settle;
        check(m && !r && !l && V==1024, "monobit dat, runs va longest truot, V=1024");

        $display("KB7: ket muc 1 giua khoi"); sc = 7;
        reset; block(0, 300); bitw(1'b0);
        rep_at = 0;
        for (i = 1; i <= 60; i = i + 1) begin
            bitw(1'b1); @(posedge clk); #1;
            if (rep && rep_at == 0) rep_at = i;
        end
        settle;
        check(rep_at == 41, "rep_fail dung bit lap thu 41");
        check(alarm && bc == 0, "alarm bat khi chua het khoi");
        @(negedge clk) clr = 1; @(negedge clk) clr = 0; @(negedge clk);
        check(!alarm, "alarm_clr xoa duoc alarm");

        $display("KB8: bao dong sau 3 khoi truot lien tiep"); sc = 8;
        reset; block(3, 1024); block(3, 1024); settle;
        check(!alarm && fc == 2, "2 khoi truot: chua bao dong");
        block(0, 1024); settle;
        check(!alarm && bc == 3, "khoi dat xoa bo dem lien tiep");
        block(3, 1024); block(3, 1024); block(3, 1024); settle;
        check(alarm && fc == 5, "3 khoi truot lien tiep: bao dong");
        repeat (100) @(negedge clk);

        $display("KB9: bit_valid ngat quang va reset giua khoi"); sc = 9;
        reset; block(1, 500); reset;
        for (t0 = 0; t0 < 1024; t0 = t0 + 1) begin
            bitw(t0[1]); @(negedge clk) vld = 0; d = ~d;
            repeat (t0 % 4) @(negedge clk);
        end
        settle;
        check(bc==1 && S==512 && V==512 && v1==128, "ket qua giong KB5, du lieu rac bi bo qua");

        $display("TONG KET: %0d dat, %0d loi -> %s", ok, bad, bad ? "FAIL" : "PASS");
        $finish;
    end
endmodule
