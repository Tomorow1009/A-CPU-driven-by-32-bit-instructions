`timescale 1ns/1ps

module trig_fast
#(
    parameter ITER_NUM  = 16,      // ��������
    parameter DATA_W    = 16       // ����16λ���ܴ���atan��
)
(
    input   wire                    clk,
    input   wire                    rst_n,
    input   wire                    valid_in,
    input   wire signed [DATA_W-1:0] x_rad,        // ���뻡�� Q15
    
    output  reg                     valid_out,
    output  wire signed [7:0] sin_8bit,       // ��� Q15
    output  wire signed [7:0] cos_8bit        // ��� Q15
);

reg signed [DATA_W-1:0] sin_out;      // ��� Q15 
reg signed [DATA_W-1:0] cos_out;      // ��� Q15 
// ---------------------- ��ȷ�� Q15 atan(1/2^i) �� ----------------------
localparam ATAN_TAB_LEN = 16;
wire signed [DATA_W-1:0] atan_tab [0:ATAN_TAB_LEN-1];

assign atan_tab[0]  = 16'sd25736;
assign atan_tab[1]  = 16'sd15193;
assign atan_tab[2]  = 16'sd8027;
assign atan_tab[3]  = 16'sd4075;
assign atan_tab[4]  = 16'sd2045;
assign atan_tab[5]  = 16'sd1024;
assign atan_tab[6]  = 16'sd512;
assign atan_tab[7]  = 16'sd256;
assign atan_tab[8]  = 16'sd128;
assign atan_tab[9]  = 16'sd64;
assign atan_tab[10] = 16'sd32;
assign atan_tab[11] = 16'sd16;
assign atan_tab[12] = 16'sd8;
assign atan_tab[13] = 16'sd4;
assign atan_tab[14] = 16'sd2;
assign atan_tab[15] = 16'sd1;

// CORDIC ����ϵ�� K = 0.60725 (Q15)
localparam K_COEF = 16'sd19898;

reg [4:0] iter_cnt;
reg signed [DATA_W-1:0] x_reg;
reg signed [DATA_W-1:0] y_reg;
reg signed [DATA_W-1:0] z_reg;

// Sign-extend to 17 bits — prevents overflow during intermediate arithmetic
wire signed [16:0] x17 = {x_reg[15], x_reg};
wire signed [16:0] y17 = {y_reg[15], y_reg};
reg signed [16:0] next_x;
reg signed [16:0] next_y;

localparam IDLE = 1'b0;
localparam CALC = 1'b1;
reg curr_state;

always @(posedge clk or posedge rst_n) begin
    if(rst_n) begin
        curr_state <= IDLE;
        iter_cnt   <= 5'd0;
        x_reg      <= 16'sd0;
        y_reg      <= 16'sd0;
        z_reg      <= 16'sd0;
        valid_out  <= 1'b0;
        sin_out    <= 16'sd0;
        cos_out    <= 16'sd0;
    end
    else begin
        case(curr_state)
        IDLE: begin
            valid_out <= 1'b0;
            if(valid_in) begin
                curr_state <= CALC;
                iter_cnt   <= 5'd0;
                x_reg      <= K_COEF;
                y_reg      <= 16'sd0;
                z_reg      <= x_rad;
            end
        end
        
        CALC: begin
            if(iter_cnt < ITER_NUM) begin
                if(z_reg > 16'sd0) begin
                    next_x = x17 - (y17 >>> iter_cnt);
                    next_y = y17 + (x17 >>> iter_cnt);
                    z_reg <= z_reg - atan_tab[iter_cnt];
                end
                else begin
                    next_x = x17 + (y17 >>> iter_cnt);
                    next_y = y17 - (x17 >>> iter_cnt);
                    z_reg <= z_reg + atan_tab[iter_cnt];
                end

                // saturation to 16-bit signed range
                if (next_x > 17'sd32767)
                    x_reg <= 16'sd32767;
                else if (next_x < -17'sd32768)
                    x_reg <= -16'sd32768;
                else
                    x_reg <= next_x[15:0];

                if (next_y > 17'sd32767)
                    y_reg <= 16'sd32767;
                else if (next_y < -17'sd32768)
                    y_reg <= -16'sd32768;
                else
                    y_reg <= next_y[15:0];

                iter_cnt <= iter_cnt + 1'd1;
            end

            else begin
                curr_state <= IDLE;
                valid_out  <= 1'b1;
                cos_out    <= x_reg;
                sin_out    <= y_reg;
            end
        end
        endcase
    end
end

assign sin_8bit = sin_out[15:8];
assign cos_8bit = cos_out[15:8];


endmodule