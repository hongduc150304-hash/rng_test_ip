// monobit_test.v - Dem so bit 1 trong khoi n bit (SP 800-22, muc 2.1)
`timescale 1ns/1ps
module monobit_test #(
    parameter LOG2N = 10
)(
    input  wire           clk,
    input  wire           rst_n,
    input  wire           bit_valid,
    input  wire           bit_in,
    input  wire           last,       // bit hien tai la bit cuoi khoi
    output reg  [LOG2N:0] ones_cnt    // chot tai cuoi khoi
);
    reg  [LOG2N:0] cnt;
    wire [LOG2N:0] nxt = cnt + bit_in;

    always @(posedge clk) begin
        if (!rst_n) begin
            cnt      <= 0;
            ones_cnt <= 0;
        end else if (bit_valid) begin
            if (last) begin
                ones_cnt <= nxt;
                cnt      <= 0;
            end else
                cnt      <= nxt;
        end
    end
endmodule
