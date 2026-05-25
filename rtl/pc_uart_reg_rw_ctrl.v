
// PC通过串口读写寄存器控制模�?
// 串口读写指令不完整，�?要补�?

module pc_uart_reg_rw_ctrl(
    input  clk,               // 12MHz
    input  RxD,
    output TxD,
    input  [7:0] Rdout,       // 数据寄存�?30
    output reg run,           // LED0，高电平表示运行模式，低电平表示程序下载模式
    output reg wen,           // 指令寄存器写使能
    output reg clear_IP,      // 指令寄存器读地址清零，用于程序初始化
    output reg [7:0] address, // 指令寄存器写地址
    output reg [31:0] data    // 指令寄存器写数据，data[0]连接LED1
    );

    reg [7:0] GPin;           // 从FPGA返回PC的串口�??
    reg TxD_start;            
    wire [7:0] GPout;         // 从PC发�?�FPGA的串口�??
    wire RxD_data_ready;

    reg clear_addr;           // 指令寄存器写地址清零，用于程序下载初始化
    reg addr_add;             // 指令寄存器写地址�?1
 
    uart uut_uart(
        .clk            ( clk            ),
        .RxD            ( RxD            ), 
        .TxD            ( TxD            ), 
        .RxD_data_ready ( RxD_data_ready ), 
        .TxD_start      ( TxD_start      ), 
        .GPout          ( GPout          ), 
        .GPin           ( GPin           )
        );
 
    parameter IDLE = 2'b00, WRITE = 2'b01, READ = 2'b10, UNREAD = 2'b11;
 
    reg [1:0] state, next;
 
    always @(posedge clk)
        state <= next;
 
    reg RxD_data_ready_d;
    always @(posedge clk) RxD_data_ready_d <= RxD_data_ready;
    //UART read and write command
    always @(posedge clk)
        if(RxD_data_ready_d) begin//
            casex(GPout[7:0])
                8'h01: begin
                    run<=run;
                    clear_addr<=1'b1;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=0;
                end
                8'h02: begin
                    run<=1'b0;
                    clear_addr<=0;
                    clear_IP<=1'b1;
                    wen<=0;
                    addr_add<=0;
                end
                8'h04: begin
                    run<=run;
                    clear_addr<=0;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=1'b1;
                end
                8'h08: begin
                    run<=1'b1;
                    clear_addr<=0;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=0;
                end
                8'h1x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[3:0]<=GPout[3:0];
                end
                8'h2x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[7:4]<=GPout[3:0];
                end
                8'h3x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[11:8]<=GPout[3:0];
                end
                8'h4x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[15:12]<=GPout[3:0];
                end
                8'h5x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[19:16]<=GPout[3:0];
                end
                8'h6x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[23:20]<=GPout[3:0];
                end
                8'h7x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=0;addr_add<=0;
                    data[27:24]<=GPout[3:0];
                end
                8'h8x: begin
                    run<=0;clear_addr<=0;clear_IP<=0;
                    wen<=1'b1;addr_add<=0;
                    data[31:28]<=GPout[3:0];//8'h(1-8)x data赋�?? + 8'h8x写使�?
                end
                8'he0: begin
                    run<=run;
                    clear_addr<=0;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=0;
                    GPin[7:0]<=8'ha7;
                end
                8'ha0: begin
                    run<=run;
                    clear_addr<=0;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=0;
                    GPin[7:0]<=Rdout;
                end
                8'hb0: begin
                    run<=run;
                    clear_addr<=0;
                    clear_IP<=0;
                    wen<=0;
                    addr_add<=0;
                    GPin[7:0]<=address;//8'a0\8'b0\8'e0串口发�?�数据，run和GPin[7:0]
                end
                
                default: GPin[7:0]<=GPin[7:0];
            endcase
        end
     
     //posedge addr_add or posedge clear_addr
    always @ (posedge clear_addr or posedge addr_add) //写地�?改变时，根据对应的标志位对写地址进行操作
        if(clear_addr)
            address <= 0;
        else    if(addr_add)
            address <= address + 1;
        else
            address <= address;
     //avoid repeat++
    
    //串口状�?�图
    //state or RxD_data_ready
    always @(*)
        case(state)
            IDLE: begin
                if(RxD_data_ready) 
                    next=WRITE;
                else
                    next=IDLE;
            end
            WRITE: begin 
                if(GPout[7:0]==8'b1111_0000) // 串口发�?�F0，返回Gpin的�?�显示在串口输出�?
                    next=READ;
                else
                    next=IDLE;
            end
            READ: begin
                TxD_start = 1; 
                next=UNREAD;
            end
            UNREAD: begin
                TxD_start = 0; 
                next=IDLE;
            end
        endcase

    initial begin
        run         =1'b0;
        clear_addr  =1'b0;
        clear_IP    =1'b0;
        wen         =1'b0;
        addr_add    =1'b0;
        state       =IDLE;
        TxD_start   =1'b0; 
        GPin        =8'b0;
        address     =8'b0;
        data        =32'b0;
       // GPout       =8'b0;
    end    
    
endmodule
