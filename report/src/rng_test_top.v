// rng_test_top.v - Wrapper cho board Arty A7-35T
//  SW[2:0] chon nguon bit, SW[3] chon alpha, BTN0 reset, BTN1 xoa bao dong
//  LD4/LD5/LD6: dat monobit/runs/longest run, LD7: nhip khoi
//  LD0 (RGB): xanh = binh thuong, do = bao dong
`timescale 1ns/1ps
module rng_test_top #(
    parameter DIV = 100
)(
    input  wire       clk,
    input  wire [1:0] btn,
    input  wire [3:0] sw,
    output wire [3:0] led,
    output wire       led0_r,
    output wire       led0_g
);
    (* ASYNC_REG = "TRUE" *) reg [5:0] s1, s2;
    always @(posedge clk) begin
        s1 <= {btn, sw};
        s2 <= s1;
    end
    wire rst_n = ~s2[4];

    wire bit_d, bit_v, rv, mp, rp, lp, al;
    wire [15:0] blk;

    bit_source #(.DIV(DIV)) u_src (
        .clk(clk), .rst_n(rst_n), .sel(s2[2:0]), .bit_out(bit_d), .bit_valid(bit_v));

    rng_test_ip u_ip (
        .clk(clk), .rst_n(rst_n), .bit_in(bit_d), .bit_valid(bit_v),
        .alpha_sel(s2[3]), .alarm_clr(s2[5]),
        .result_valid(rv), .mono_pass(mp), .runs_pass(rp), .lrun_pass(lp),
        .ones_cnt(), .runs_cnt(), .max_run(), .v0(), .v1(), .v2(), .v3(),
        .rep_fail(), .alarm(al), .block_cnt(blk), .fail_cnt());

    reg [2:0] pwm;                      // giam do choi LED RGB con 1/8
    always @(posedge clk)
        if (!rst_n) pwm <= 0; else pwm <= pwm + 1'b1;

    assign led    = {blk[8], lp, rp, mp};
    assign led0_r = al  && (pwm == 0);
    assign led0_g = !al && (pwm == 0);
endmodule
