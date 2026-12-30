// bit_source.v - Nguon bit thu nghiem: 1 nguon tot va 4 nguon loi co chu dich
`timescale 1ns/1ps
module bit_source #(
    parameter DIV = 100                 // clk/DIV = toc do bit (100 -> 1 Mbit/s)
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] sel,
    output reg        bit_out,
    output reg        bit_valid
);
    reg [31:0] x;                       // xorshift32 (13, 17, 5)
    wire [31:0] a = x ^ (x << 13);
    wire [31:0] b = a ^ (a >> 17);
    wire [31:0] c = b ^ (b << 5);
    reg [15:0] div;
    reg [1:0]  ph;
    wire tick  = (div == DIV - 1);
    wire lt5_8 = (c[31:29] < 3'd5);     // dung voi xac suat 5/8

    always @(posedge clk) begin
        if (!rst_n) begin
            x <= 32'h1ACFFC1D; div <= 0; ph <= 0; bit_out <= 0; bit_valid <= 0;
        end else begin
            bit_valid <= tick;
            div <= tick ? 16'd0 : div + 1'b1;
            if (tick) begin
                x  <= c;
                ph <= ph + 1'b1;
                case (sel)
                    3'd0:    bit_out <= c[31];                       // tot
                    3'd1:    bit_out <= lt5_8;                       // lech: P(1)=5/8
                    3'd2:    bit_out <= lt5_8 ? bit_out : ~bit_out;  // tuong quan
                    3'd3:    bit_out <= ph[1];                       // tuan hoan 0011
                    default: bit_out <= 1'b0;                        // ket muc 0
                endcase
            end
        end
    end
endmodule
