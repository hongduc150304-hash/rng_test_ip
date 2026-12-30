// runs_test.v - Dem tong so chuoi (run) trong khoi n bit (SP 800-22, muc 2.3)
// V = 1 + so lan bit hien tai khac bit lien truoc trong cung khoi
`timescale 1ns/1ps
module runs_test #(
    parameter LOG2N = 10
)(
    input  wire           clk,
    input  wire           rst_n,
    input  wire           bit_valid,
    input  wire           bit_in,
    input  wire           first,      // bit hien tai la bit dau khoi
    input  wire           last,
    output reg  [LOG2N:0] runs_cnt    // chot tai cuoi khoi
);
    reg  [LOG2N:0] cnt;
    reg            prev;
    wire [LOG2N:0] nxt = first ? {{LOG2N{1'b0}}, 1'b1}
                               : cnt + (bit_in ^ prev);

    always @(posedge clk) begin
        if (!rst_n) begin
            cnt      <= 0;
            prev     <= 1'b0;
            runs_cnt <= 0;
        end else if (bit_valid) begin
            prev <= bit_in;
            cnt  <= nxt;
            if (last) runs_cnt <= nxt;
        end
    end
endmodule
