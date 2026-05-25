// 3x3 Convolution Hardware Accelerator
// 9 x 8-bit kernel buffer + 9 x 8-bit data buffer
// Single-cycle MAC: result = sum(kernel[i] * data[i]) for i=0..8

module conv_accel(
    input  clk,
    input  reset,
    input  kern_wr,         // write to kernel buffer
    input  data_wr,         // write to data buffer
    input  clear,           // clear all buffers
    input  [3:0] buf_idx,   // buffer index (0~8)
    input  [7:0] din,       // data input
    input  exec,            // execute convolution strobe
    output [7:0] result,    // convolution result (low 8 bits)
    output oflow            // overflow flag (1 if sum > 255)
);

    reg [7:0] kernel [0:8];
    reg [7:0] data_buf [0:8];
    integer i;

    // Buffer write and clear
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 9; i = i + 1) begin
                kernel[i]   <= 8'd0;
                data_buf[i] <= 8'd0;
            end
        end
        else if (clear) begin
            for (i = 0; i < 9; i = i + 1) begin
                kernel[i]   <= 8'd0;
                data_buf[i] <= 8'd0;
            end
        end
        else if (kern_wr) begin
            kernel[buf_idx] <= din;
        end
        else if (data_wr) begin
            data_buf[buf_idx] <= din;
        end
    end

    // Combinational convolution MAC
//    reg [19:0] accum;
//    always @(*) begin
//        accum = 20'd0;
//        if(exec) begin
//            for (i = 0; i < 9; i = i + 1) begin
//                accum = accum + (kernel[i] * data_buf[i]);
//            end
//        end
//    end

    // Combinational convolution MAC
   // 假设输入为8位，乘法结果为16位，9个数相加需要20位
    wire [15:0] mult [0:8];
    wire [19:0] sum_l1_0, sum_l1_1, sum_l1_2, sum_l1_3; // 第一级加法
    wire [19:0] sum_l2_0, sum_l2_1;                     // 第二级加法
    
    // 乘法层
    genvar j;
    generate
        for (j = 0; j < 9; j = j + 1) begin : mult_gen
            // 显式声明位宽，防止符号位扩展错误
            assign mult[j] = kernel[j] * data_buf[j]; 
        end
    endgenerate
    
    // 第一级加法树 (两两相加，注意位宽扩展防溢出)
    assign sum_l1_0 = {4'b0, mult[0]} + {4'b0, mult[1]};
    assign sum_l1_1 = {4'b0, mult[2]} + {4'b0, mult[3]};
    assign sum_l1_2 = {4'b0, mult[4]} + {4'b0, mult[5]};
    assign sum_l1_3 = {4'b0, mult[6]} + {4'b0, mult[7]};
    
    // 第二级加法树
    assign sum_l2_0 = sum_l1_0 + sum_l1_1;
    assign sum_l2_1 = sum_l1_2 + sum_l1_3;
    
    // 第三级最终相加
    reg [19:0] accum;
    always @(*) begin
        if(exec)
            // 加上剩下的 mult[8]
            accum = sum_l2_0 + sum_l2_1 + {4'b0, mult[8]};
        else
            accum = 20'd0;
    end


    assign result = accum[7:0];
    assign oflow  = (accum > 20'd255);//save in Rflag(reg[31])

endmodule
