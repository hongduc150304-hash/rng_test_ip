// tb_top.v - Mo phong toan he thong tren board voi 5 nguon bit (DIV = 4 cho nhanh)
`timescale 1ns/1ps
module tb_top;
    parameter NB = 1000;
    reg clk = 0; reg [1:0] btn = 1; reg [3:0] sw = 0;
    always #5 clk = ~clk;
    wire [3:0] led; wire rr, gg;
    rng_test_top #(.DIV(4)) dut (.clk(clk), .btn(btn), .sw(sw), .led(led), .led0_r(rr), .led0_g(gg));
    integer s, k, fm, fr, fl, ff, ab;
    initial begin
        $display("sw[3:0] | truot monobit | truot runs | truot longest | truot it nhat 1 | khoi bao dong dau tien");
        for (s = 0; s < 10; s = s + 1) begin
            @(negedge clk) btn = 1; sw = {s >= 5, 3'd0} | (s % 5);
            repeat (10) @(negedge clk); btn = 0;
            k = 0; fm = 0; fr = 0; fl = 0; ff = 0; ab = -1;
            while (k < NB) begin
                @(negedge clk);
                if (dut.al && ab < 0) ab = k;
                if (dut.rv) begin
                    k = k + 1;
                    fm = fm + !dut.mp; fr = fr + !dut.rp; fl = fl + !dut.lp;
                    ff = ff + !(dut.mp && dut.rp && dut.lp);
                end
            end
            $display("%b    | %0d | %0d | %0d | %0d | %0d", sw, fm, fr, fl, ff, ab);
        end
        $finish;
    end
endmodule
