`include "CPU.vh"

// 取指令�?�指令译码�?�运算执行�?�数据寄存器模块


module ALU_data_reg(
    input  clk, 
    input  reset, 
    input  clear_IP,           // 指令寄存器读地址清零，用于程序初始化
    input  go,                 // CPU运行指令标志
    input  [31:0] instruction, // 指令寄存器读数据
    output reg [7:0] IP,       // 指令寄存器读地址
    output [7:0] Rdout,        // 数据寄存�??30
    output [7:0] Rflag         // 数据寄存�??31
    );

    integer i;//循环变量说明
    // Data Registers 数据寄存�??
    reg [7:0] Reg [0:31];
    
    // Use these to Read the Special Registers 用下列定义的线读特殊寄存�??
    assign Rdout = Reg[30];
    assign Rflag = Reg[31];
    
    // Use these to Write to the Flags and Din Registers 用下列定义写特殊寄存�??
    `define RFLAG Reg[31]
        //`SHFT 记录移位被消除的那一�??
        //`OFLW记录是否计算溢出，若溢出，放回地�??再次进行计算
    
    // Instructon Decoder 指令译码
    wire [2:0] cmd_grp  = instruction[31:29];    //命令�??
    wire [2:0] cmd      = instruction[28:26];    //命令
    wire       arg1_typ = instruction[25];    //数据1类型
    wire [7:0] arg1     = instruction[24:17];    //数据1
    wire       arg2_typ = instruction[16];    //数据2类型
    wire [7:0] arg2     = instruction[15: 8];    //数据2
    wire [7:0] addr     = instruction[ 7: 0];    //地址
    reg  [7:0] cnum, cloc;
    reg  [15:0] word, s_word;
    reg  cond;

    // Convolution accelerator control signals
    wire        is_conv      = (cmd_grp == `CONV) && go;
    wire        conv_kern_wr = is_conv && (cmd == `CONV_LD_KERN);
    wire        conv_data_wr = is_conv && (cmd == `CONV_LD_DATA);
    wire        conv_exec    = is_conv && (cmd == `CONV_EXEC);
    wire        conv_clear   = is_conv && (cmd == `CONV_CLR);
    wire  [3:0] conv_buf_idx = arg2[3:0];
    wire  [7:0] conv_din     = get_number(arg1_typ,arg1);
    wire  [7:0] conv_result;
    wire        conv_oflow;
    //若换成reg型，还得考虑复位、赋初�?�initial
    
    wire        is_trig        = (cmd_grp == `TRIG) && go;
    wire  [15:0] x_rad         = {8'b0,get_number(arg1_typ, arg1)};
    wire        valid_in       = is_trig && (cmd == `SIN_COS);
    wire        valid_out;
    wire  [7:0] sin_8bit;
    wire  [7:0] cos_8bit;
    reg         ir_valid_in;
    
    always@(posedge clk or posedge reset) begin
        if(reset)
            ir_valid_in <= 1'b0;
        else
            ir_valid_in <= valid_in;
    end
    
    conv_accel uut_conv(
        .clk      ( clk         ),
        .reset    ( reset       ),
        .kern_wr  ( conv_kern_wr),
        .data_wr  ( conv_data_wr),
        .clear    ( conv_clear  ),
        .buf_idx  ( conv_buf_idx),
        .din      ( conv_din    ),
        .exec     ( conv_exec   ),
        .result   ( conv_result ),
        .oflow    ( conv_oflow  )
    );

    trig_fast uut_trig(                                    
        .clk         (clk),
        .rst_n       (reset),
        .valid_in    (ir_valid_in ),
        .x_rad       (x_rad    ),      
        .valid_out   (valid_out),
        .sin_8bit    (sin_8bit ),   
        .cos_8bit    (cos_8bit )    
     );
     
    //reset高电平有�??
    always @(posedge clk or posedge reset) begin
        if(reset) begin
            IP <= 8'b0;
            for(i=0;i<32;i=i+1)begin
                Reg[i] <= 8'b0;//寄存器初始化
            end
        end
        else if(clear_IP) IP <= 8'b0;
        
        else if (go) begin                   // 当CPU运行单元运行标志位为1时，运行ALU单元
            if(IP < 255)                // 当IP小于255时，IP加一
                IP <= IP + 8'b1;
            case (cmd_grp)
                 `MOV: begin
                    //cnum = get_number(arg2_typ, arg2);
                    case (cmd)
                        `SHL: begin
                            cnum = get_number(arg1_typ, arg1);
                            `RFLAG[`SHFT] <= cnum[7];
                            cnum = {cnum[6:0], 1'b0};
                        end
                        `SHR: begin
                            cnum = get_number(arg1_typ, arg1);
                            `RFLAG[`SHFT] <= cnum[0];
                            cnum = {1'b0, cnum[7:1]};
                        end
                        `PUR:begin
                            cnum = get_number(arg2_typ, arg2);
                        end
                    endcase
                    Reg[get_locaton(arg1_typ, arg1)] <= cnum;
                end
                    
                `ACC: begin
                    cnum = get_number(arg2_typ, arg2);
                    cloc = get_locaton(arg1_typ, arg1);
                    word = 16'b0;
                    s_word = 16'b0;//初始化，防止过去值对现在产生干扰
                    case (cmd)
                        `UAD: word   = Reg[ cloc ] + cnum;
                        `SAD: s_word = $signed( Reg[ cloc ] ) + $signed( cnum ); 
                        `UMT: word   = Reg[ cloc ] * cnum;
                        `SMT: s_word = $signed( Reg[ cloc ] ) * $signed( cnum ); 
                        `AND: cnum   = Reg[ cloc ] & cnum;
                        `OR : cnum   = Reg[ cloc ] | cnum;
                        `XOR: cnum   = Reg[ cloc ] ^ cnum;//异或
                        `NOT: cnum   = ~Reg[ cloc ];
                    endcase
                    if (cmd[2] == 0) begin
                        if (cmd[0] == 0) 
                        begin // Unsigned additon or multplicaton
                            cnum = word[7:0];
                            `RFLAG[`OFLW] <= (word > 255);
                        end
                        else 
                        begin // Signed additon or multplicaton
                            cnum = s_word[7:0];
                            `RFLAG[`OFLW] <= (s_word > 127 || s_word < -128);
                        end
                    end
                    else begin
                        `RFLAG[`OFLW] <= 1'b0;//逻辑运算不溢�??
                    end
                    Reg[cloc] <= cnum;
                end
                    
                `JMP: begin
                    cnum = get_number(arg1_typ, arg1);
                    cloc = get_number(arg2_typ, arg2);
                    case (cmd)
                        `UNC: cond = 1;
                        `EQ:  cond = ( cloc == cnum );
                        `ULT: cond = ( cloc < cnum );//Unsigned <
                        `SLT: cond = ( $signed( cloc ) < $signed( cnum ) );//signed <
                        `ULE: cond = ( cloc <= cnum );//Unsigned <=
                        `SLE: cond = ( $signed( cloc ) <= $signed( cnum ) );//signed <=
                        default: cond = 0;//不跳�??
                    endcase
                    if (cond) IP<= addr;
                end
                
                `NOP:begin

                end//空指令？

                `CONV: begin
                    if (cmd == `CONV_EXEC) begin
                        Reg[addr] <= conv_result;
                        `RFLAG[`OFLW] <= conv_oflow;
                    end
                end
                
                `TRIG:begin
                    cnum = get_locaton(arg1_typ, arg1);
                    cloc = get_locaton(arg2_typ, arg2);
                    if(cmd == `SIN_COS && valid_out) begin//limit valid OK ,then input
                        Reg[cnum] <= sin_8bit;
                        Reg[cloc] <= cos_8bit;
                    end
                    //addr��λ����ס
                 end
//                `TRIG:begin
//                    if()
//                end

                /* `ATC: begin
                    if (`RFLAG[cmd]) IP<= addr;
                    `RFLAG[cmd] <= 0;//清除标志�??
                end */
            endcase
        end
        //if (reset || clear_IP) IP<= 8'b0;    //复位或电脑PC发清零读取指令地�??时，将读取指令地�??清零
    end
    
    // 参数输入为数�??
    function [7:0] get_number;
        input arg_type;
        input [7:0] arg;
        begin
            case (arg_type)
                `REG: get_number = Reg[arg[5:0]];
                `NUM:get_number = arg;
                //`IND: get_number = Reg[ Reg[arg[5:0]][5:0]];
            endcase
        end
    endfunction
    
    // 参数输入为地�??
    function [5:0] get_locaton;
        input arg_type;
        input [7:0] arg;
        begin
            case (arg_type)
                `REG: get_locaton = arg[5:0];
                `NUM:get_locaton = arg;
                //`IND: get_locaton = Reg[arg[5:0]][5:0];
            endcase
        end
    endfunction
    
endmodule


