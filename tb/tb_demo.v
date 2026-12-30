// tb_demo.v - Kich ban thao tac tren board (cong tac, nut nhan), ghi vet cho video mo phong
`timescale 1ns/1ps
module tb_demo;
    reg clk = 0; reg [1:0] btn = 1; reg [3:0] sw = 4'b1000;
    always #5 clk = ~clk;
    wire [3:0] led; wire rr, gg;
    rng_test_top #(.DIV(4)) dut (.clk(clk), .btn(btn), .sw(sw), .led(led), .led0_r(rr), .led0_g(gg));
    integer f, nb = 0, rlog = 0; reg al = 0;
    always @(negedge clk) begin
        if (dut.bit_v) begin
            nb = nb + 1;
            #20;
            if (rlog > 0) begin
                $fdisplay(f, "R %0d %b %0d", nb, dut.u_ip.u_lrun.prev, dut.u_ip.u_lrun.rep);
                rlog = rlog - 1;
            end
        end
    end
    always @(negedge clk) begin
        if (dut.rv) $fdisplay(f, "B %0d %0d %0d %0d %0d %0d %0d %0d %b %b %b", nb, dut.u_ip.ones_cnt,
            dut.u_ip.runs_cnt, dut.u_ip.v0, dut.u_ip.v1, dut.u_ip.v2, dut.u_ip.v3, dut.u_ip.max_run,
            dut.mp, dut.rp, dut.lp);
        if (dut.al != al) begin al = dut.al; $fdisplay(f, "A %0d %b", nb, al); end
    end
    task blocks(input integer n); repeat (n) begin @(posedge dut.rv); end endtask
    task src(input [2:0] s); begin repeat (40) @(negedge clk); sw[2:0] = s; $fdisplay(f, "W %0d %b", nb, sw); end endtask
    task clear; begin repeat (400) @(negedge clk); btn[1] = 1; $fdisplay(f, "C %0d", nb); repeat (20) @(negedge clk); btn[1] = 0; end endtask
    initial begin
        f = $fopen("demo_trace.txt", "w");
        $fdisplay(f, "W 0 %b", sw);
        repeat (10) @(negedge clk); btn = 0;
        blocks(10);
        src(3'd1); blocks(12); src(3'd0); blocks(3); clear; blocks(2);
        src(3'd2); blocks(12); src(3'd0); blocks(3); clear; blocks(2);
        src(3'd3); blocks(12); src(3'd0); blocks(3); clear; blocks(2);
        rlog = 60; src(3'd4); blocks(7); clear; blocks(6);
        repeat (50) @(negedge clk);
        $fclose(f); $finish;
    end
endmodule
