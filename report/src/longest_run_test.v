// longest_run_test.v - Chuoi lap dai nhat
//  (1) SP 800-22 muc 2.4, M = 8, K = 3: moi doan 8 bit lay chuoi 1 dai nhat,
//      xep vao v0 (<=1), v1 (=2), v2 (=3), v3 (>=4)
//  (2) max_run : chuoi bit giong nhau (0 hoac 1) dai nhat trong ca khoi
//  (3) rep_fail: chuoi lap hien tai dat REP_LIMIT -> bao ngay, khong cho het khoi
//      (nguyen ly Repetition Count Test, SP 800-90B muc 4.4.1)
`timescale 1ns/1ps
module longest_run_test #(
    parameter LOG2N     = 10,
    parameter REP_LIMIT = 41
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             bit_valid,
    input  wire             bit_in,
    input  wire             first,
    input  wire             last,
    input  wire [2:0]       pos,       // vi tri bit trong doan 8 bit
    output reg  [LOG2N-3:0] v0, v1, v2, v3,
    output reg  [LOG2N:0]   max_run,
    output reg              rep_fail   // xung theo tung bit khi con lap
);
    // ---------- (1) chuoi 1 dai nhat trong doan 8 bit ----------
    reg  [3:0] cur1, best1;
    wire [3:0] cur1_p  = (pos == 0) ? 4'd0 : cur1;
    wire [3:0] best1_p = (pos == 0) ? 4'd0 : best1;
    wire [3:0] cur1_n  = bit_in ? cur1_p + 4'd1 : 4'd0;
    wire [3:0] best1_n = (cur1_n > best1_p) ? cur1_n : best1_p;
    wire       seg_end = (pos == 3'd7);

    reg  [LOG2N-3:0] c0, c1, c2, c3;
    wire [LOG2N-3:0] n0 = c0 + (seg_end && best1_n <= 4'd1);
    wire [LOG2N-3:0] n1 = c1 + (seg_end && best1_n == 4'd2);
    wire [LOG2N-3:0] n2 = c2 + (seg_end && best1_n == 4'd3);
    wire [LOG2N-3:0] n3 = c3 + (seg_end && best1_n >= 4'd4);

    // ---------- (2) chuoi lap dai nhat trong khoi ----------
    reg              prev;
    reg  [LOG2N:0]   run, best;
    wire [LOG2N:0]   run_n  = (first || bit_in != prev) ? 1 : run + 1'b1;
    wire [LOG2N:0]   best_n = (first || run_n > best) ? run_n : best;

    // ---------- (3) chuoi lap lien tuc, khong bi cat o ranh gioi khoi ----------
    localparam RW = 8;
    localparam [RW-1:0] REP = REP_LIMIT;
    reg  [RW-1:0] rep;
    reg           seen;
    wire          same  = seen && (bit_in == prev);
    wire [RW-1:0] rep_n = !same ? 1 : (rep == REP) ? REP : rep + 1'b1;

    always @(posedge clk) begin
        if (!rst_n) begin
            cur1 <= 0; best1 <= 0;
            c0 <= 0; c1 <= 0; c2 <= 0; c3 <= 0;
            v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0;
            prev <= 0; run <= 0; best <= 0; max_run <= 0;
            rep <= 0; seen <= 0; rep_fail <= 0;
        end else begin
            rep_fail <= bit_valid && (rep_n == REP);
            if (bit_valid) begin
                cur1 <= cur1_n;
                best1 <= best1_n;
                prev <= bit_in;
                run  <= run_n;
                best <= best_n;
                rep  <= rep_n;
                seen <= 1'b1;
                if (last) begin
                    v0 <= n0; v1 <= n1; v2 <= n2; v3 <= n3;
                    max_run <= best_n;
                    c0 <= 0; c1 <= 0; c2 <= 0; c3 <= 0;
                end else begin
                    c0 <= n0; c1 <= n1; c2 <= n2; c3 <= n3;
                end
            end
        end
    end
endmodule
