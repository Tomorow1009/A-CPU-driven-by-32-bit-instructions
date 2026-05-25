`include "CPU.vh"

// CPU Module

module CPU_top(
    input  clk,   // 12MHz
    input  reset, 
    input  RxD,
    output TxD,
    output run,    // LED0，高电平表示运行模式，低电平表示程序下载模式
    output [7:0] Rdout
);

    wire wen;                // 指令寄存器写使能
    wire clear_IP;           // 指令寄存器读地址清零，用于程序初始化
    wire [7:0]  address;     // 指令寄存器写地址
    wire [7:0]  IP;          // 指令寄存器读地址
    wire [31:0] data;        // 指令寄存器写数据
    wire [31:0] instruction; // 指令寄存器读数据
    //wire [7:0] Rdout;        // 数据寄存�??30
    wire [7:0] Rflag;        // 数据寄存�??31，标志位寄存�??
       
    // Clock circuitry
    reg [24:0] cnt;
    localparam CntMax = 49; // CPU工作频率�?1MHz (50MHz / 50 = 1MHz)5900
    always @(posedge clk)
        if (reset == 1)
            cnt <= 0;
        else
            cnt <= (cnt == CntMax) ? 0 : cnt + 1;
    
    
    //串口的接收�?�发送和PC读写寄存器控制指令的定义
    pc_uart_reg_rw_ctrl uut_pc_uart_reg(
        .clk      ( clk      ),
        .RxD      ( RxD      ),
        .TxD      ( TxD      ),
        .Rdout    ( Rdout    ),
        .run      ( run      ),
        .wen      ( wen      ), 
        .clear_IP ( clear_IP ), 
        .address  ( address  ), 
        .data     ( data     )  
    );

//    instruction_reg uut_dram(
//        .a    ( address     ), 
//        .d    ( data        ), 
//        .clk  ( clk         ),
//        .we   ( wen         ), 
//        .dpra ( IP          ), 
//        .dpo  ( instruction )  
//        );
     // Program Memory 使用IP生成双端口RAM作为指令寄存�?? 256 * 35bits
     instruction_reg uut_dram(
         .clka    (clk        ),
         .wea     (wen        ),// 指令寄存器写使能
         .addra   (address    ),// 指令寄存器写地址
         .dina    (data       ),// 指令寄存器写数据
         .clkb    (clk        ),
         .addrb   (IP         ),// 指令寄存器读地址
         .doutb   (instruction) // 指令寄存器读数据
    );
    // Synchronise CPU operatons to when cnt == 0
    wire go = !reset && (cnt == 0) && run; // CPU运行指令标志

    // Instructon Cycle
    ALU_data_reg uut_alu(
        .clk         ( clk         ), 
        .reset       ( reset       ), 
        .clear_IP    ( clear_IP    ),
        .go          ( go          ),
        .instruction ( instruction ),
        .IP          ( IP          ),
        .Rdout       ( Rdout       ),
        .Rflag       ( Rflag       )
        );
    
endmodule


