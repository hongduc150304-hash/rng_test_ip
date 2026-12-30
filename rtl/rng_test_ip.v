// rng_test_ip.v - IP kiem tra ngau nhien online: monobit, runs, chuoi lap dai nhat
`timescale 1ns/1ps
module rng_test_ip #(
    parameter        LOG2N      = 10,   // n = 2^LOG2N bit moi khoi, 7..12
    parameter        REP_LIMIT  = 41,   // nguong chuoi lap bao tuc thi
    parameter        FAIL_LIMIT = 3,    // so khoi truot lien tiep de bao dong
    parameter [12:0] T_MONO_A = 82,
    parameter [12:0] T_MONO_B = 105,
    parameter [12:0] T_PRE    = 128,
    parameter [16:0] K_RUNS_A = 42202,
    parameter [16:0] K_RUNS_B = 53912,
    parameter [35:0] T_LRUN_A = 36'd73056841,
    parameter [35:0] T_LRUN_B = 36'd75637056
)(
    input  wire             clk,
    input  wire             rst_n,        // reset dong bo, tich cuc thap
    input  wire             bit_in,
    input  wire             bit_valid,    // co the bang 1 lien tuc
    input  wire             alpha_sel,    // 0: alpha=0.01, 1: alpha=0.001
    input  wire             alarm_clr,
    output wire             result_valid, // xung: ket qua khoi moi
    output wire             mono_pass,
    output wire             runs_pass,
    output wire             lrun_pass,
    output wire [LOG2N:0]   ones_cnt,
    output wire [LOG2N:0]   runs_cnt,
    output wire [LOG2N:0]   max_run,
    output wire [LOG2N-3:0] v0, v1, v2, v3,
    output wire             rep_fail,     // chuoi lap hien tai >= REP_LIMIT
    output reg              alarm,        // giu den khi alarm_clr hoac reset
    output reg  [15:0]      block_cnt,
    output reg  [15:0]      fail_cnt
);
    reg  [LOG2N-1:0] pos;
    reg              start;
    wire first = (pos == 0);
    wire last  = &pos;

    always @(posedge clk) begin
        if (!rst_n) begin
            pos   <= 0;
            start <= 1'b0;
        end else begin
            start <= bit_valid && last;
            if (bit_valid) pos <= pos + 1'b1;
        end
    end

    monobit_test #(.LOG2N(LOG2N)) u_mono (
        .clk(clk), .rst_n(rst_n), .bit_valid(bit_valid), .bit_in(bit_in),
        .last(last), .ones_cnt(ones_cnt));

    runs_test #(.LOG2N(LOG2N)) u_runs (
        .clk(clk), .rst_n(rst_n), .bit_valid(bit_valid), .bit_in(bit_in),
        .first(first), .last(last), .runs_cnt(runs_cnt));

    longest_run_test #(.LOG2N(LOG2N), .REP_LIMIT(REP_LIMIT)) u_lrun (
        .clk(clk), .rst_n(rst_n), .bit_valid(bit_valid), .bit_in(bit_in),
        .first(first), .last(last), .pos(pos[2:0]),
        .v0(v0), .v1(v1), .v2(v2), .v3(v3),
        .max_run(max_run), .rep_fail(rep_fail));

    decision_unit #(
        .LOG2N(LOG2N), .T_MONO_A(T_MONO_A), .T_MONO_B(T_MONO_B), .T_PRE(T_PRE),
        .K_RUNS_A(K_RUNS_A), .K_RUNS_B(K_RUNS_B),
        .T_LRUN_A(T_LRUN_A), .T_LRUN_B(T_LRUN_B)
    ) u_dec (
        .clk(clk), .rst_n(rst_n), .start(start), .alpha_sel(alpha_sel),
        .ones_cnt(ones_cnt), .runs_cnt(runs_cnt),
        .v0(v0), .v1(v1), .v2(v2), .v3(v3),
        .done(result_valid),
        .mono_pass(mono_pass), .runs_pass(runs_pass), .lrun_pass(lrun_pass));

    // ---------- khoi bao dong ----------
    localparam [3:0] FL = FAIL_LIMIT;
    reg  [3:0] consec;
    wire       blk_fail = result_valid && !(mono_pass && runs_pass && lrun_pass);
    wire       con_hit  = blk_fail && (consec + 4'd1 >= FL);

    always @(posedge clk) begin
        if (!rst_n) begin
            alarm <= 0; consec <= 0; block_cnt <= 0; fail_cnt <= 0;
        end else begin
            if (result_valid) begin
                block_cnt <= block_cnt + 1'b1;
                if (blk_fail) begin
                    if (~&fail_cnt) fail_cnt <= fail_cnt + 1'b1;
                    if (consec < FL) consec <= consec + 1'b1;
                end else
                    consec <= 0;
            end
            // loi moi duoc uu tien hon lenh xoa
            if (rep_fail || con_hit) alarm <= 1'b1;
            else if (alarm_clr) begin
                alarm  <= 1'b0;
                consec <= 0;
            end
        end
    end
endmodule
