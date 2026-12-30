// decision_unit.v - Ra quyet dinh bang so nguyen, dung chung 1 bo nhan
//  Monobit : |2S - n| <= T_MONO
//  Runs    : |2S - n| <  4*sqrt(n)  va  |n*V - 2P| * n * 2^8 <= K_RUNS * P,  P = S(n-S)
//  Longest : W0*v0^2 + W1*v1^2 + W2*v2^2 + W3*v3^2 <= T_LRUN,  Wi = round(2^12/pi_i)
//  Hau to _A: alpha = 0.01, _B: alpha = 0.001
//  Gia tri mac dinh ung voi n = 1024; n khac: chay scripts/gen_thresholds.py
`timescale 1ns/1ps
module decision_unit #(
    parameter        LOG2N    = 10,
    parameter [12:0] T_MONO_A = 82,
    parameter [12:0] T_MONO_B = 105,
    parameter [12:0] T_PRE    = 128,
    parameter [16:0] K_RUNS_A = 42202,
    parameter [16:0] K_RUNS_B = 53912,
    parameter [35:0] T_LRUN_A = 36'd73056841,
    parameter [35:0] T_LRUN_B = 36'd75637056
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             start,      // so lieu khoi da chot
    input  wire             alpha_sel,  // 0: 0.01, 1: 0.001
    input  wire [LOG2N:0]   ones_cnt,
    input  wire [LOG2N:0]   runs_cnt,
    input  wire [LOG2N-3:0] v0, v1, v2, v3,
    output reg              done,       // xung 1 chu ky
    output reg              mono_pass,
    output reg              runs_pass,
    output reg              lrun_pass
);
    localparam [LOG2N:0] N = {1'b1, {LOG2N{1'b0}}};
    localparam [16:0] W0 = 19069, W1 = 11155, W2 = 17770, W3 = 21845;

    localparam S_IDLE = 3'd0, S_LOAD = 3'd1, S_MUL = 3'd2,
               S_SAVE = 3'd3, S_CMP  = 3'd4, S_DONE = 3'd5;
    reg [2:0] state;
    reg [3:0] step;                     // 10 phep nhan: 0..9
    reg       alpha;

    // ---------- bo nhan dung chung (vua 1 DSP48E1) ----------
    reg  [23:0] ma;
    reg  [16:0] mb;
    reg  [40:0] mp;

    reg  [23:0] pq;                     // P = S(n-S)
    reg  [40:0] kp;                     // K_RUNS * P
    reg  [23:0] sq;                     // v_i^2
    reg  [35:0] acc;                    // tong co trong so

    reg  [LOG2N-3:0] vsel;
    reg  [16:0]      wsel;
    always @* begin
        case (step[2:1])                // step 2..9 -> i = (step-2)/2
            2'd1:    begin vsel = v0; wsel = W0; end
            2'd2:    begin vsel = v1; wsel = W1; end
            2'd3:    begin vsel = v2; wsel = W2; end
            default: begin vsel = v3; wsel = W3; end
        endcase
    end

    // ---------- |2S - n| va |nV - 2P| ----------
    wire signed [LOG2N+2:0] sd = $signed({1'b0, ones_cnt, 1'b0}) - $signed({2'b00, N});
    wire        [LOG2N+2:0] sa = sd[LOG2N+2] ? -sd : sd;
    reg         [12:0]      s_abs;

    wire signed [26:0] nv = $signed({{(26-LOG2N){1'b0}}, runs_cnt}) <<< LOG2N;
    wire signed [26:0] rd = nv - $signed({2'b00, pq, 1'b0});
    reg         [26:0] r_abs;
    wire        [47:0] r_lhs = {21'd0, r_abs} << (LOG2N + 8);

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= S_IDLE; step <= 0; alpha <= 0; done <= 0;
            mono_pass <= 0; runs_pass <= 0; lrun_pass <= 0;
            ma <= 0; mb <= 0; mp <= 0; pq <= 0; kp <= 0; sq <= 0; acc <= 0;
            s_abs <= 0; r_abs <= 0;
        end else begin
            done <= 1'b0;
            mp   <= ma * mb;
            case (state)
                S_IDLE: if (start) begin
                    alpha <= alpha_sel;
                    step  <= 0;
                    acc   <= 0;
                    state <= S_LOAD;
                end
                S_LOAD: begin
                    if (step == 0) begin
                        ma <= ones_cnt;
                        mb <= N - ones_cnt;
                    end else if (step == 1) begin
                        ma <= pq;
                        mb <= alpha ? K_RUNS_B : K_RUNS_A;
                    end else if (!step[0]) begin
                        ma <= vsel;
                        mb <= vsel;
                    end else begin
                        ma <= sq;
                        mb <= wsel;
                    end
                    state <= S_MUL;
                end
                S_MUL: state <= S_SAVE;
                S_SAVE: begin
                    if (step == 0)      pq  <= mp[23:0];
                    else if (step == 1) kp  <= mp;
                    else if (!step[0])  sq  <= mp[23:0];
                    else                acc <= acc + mp[35:0];
                    step  <= step + 1'b1;
                    state <= (step == 9) ? S_CMP : S_LOAD;
                end
                S_CMP: begin
                    s_abs <= sa;
                    r_abs <= rd[26] ? -rd : rd;
                    state <= S_DONE;
                end
                S_DONE: begin
                    mono_pass <= (s_abs <= (alpha ? T_MONO_B : T_MONO_A));
                    runs_pass <= (s_abs < T_PRE) && (r_lhs <= {7'd0, kp});
                    lrun_pass <= (acc <= (alpha ? T_LRUN_B : T_LRUN_A));
                    done      <= 1'b1;
                    state     <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
