`include "CPU.vh"

// 鍙栨寚浠わ拷?锟芥寚浠よ瘧鐮侊拷?锟借繍绠楁墽琛岋拷?锟芥暟鎹瘎瀛樺櫒妯″潡


module ALU_data_reg(
    input  clk, 
    input  reset, 
    input  clear_IP,           // 鎸囦护瀵勫瓨鍣ㄨ鍦板潃娓呴浂锛岀敤浜庣▼搴忓垵濮嬪寲
    input  go,                 // CPU杩愯鎸囦护鏍囧織
    input  [31:0] instruction, // 鎸囦护瀵勫瓨鍣ㄨ鏁版嵁
    output reg [7:0] IP,       // 鎸囦护瀵勫瓨鍣ㄨ鍦板潃
    output [7:0] Rdout,        // 鏁版嵁瀵勫瓨锟�?30
    output [7:0] Rflag         // 鏁版嵁瀵勫瓨锟�?31
    );

    integer i;//寰幆鍙橀噺璇存槑
    // Data Registers 鏁版嵁瀵勫瓨锟�?
    reg [7:0] Reg [0:31];
    
    // Use these to Read the Special Registers 鐢ㄤ笅鍒楀畾涔夌殑绾胯鐗规畩瀵勫瓨锟�?
    assign Rdout = Reg[30];
    assign Rflag = Reg[31];
    
    // Use these to Write to the Flags and Din Registers 鐢ㄤ笅鍒楀畾涔夊啓鐗规畩瀵勫瓨锟�?
    `define RFLAG Reg[31]
        //`SHFT 璁板綍绉讳綅琚秷闄ょ殑閭ｄ竴锟�?
        //`OFLW璁板綍鏄惁璁＄畻婧㈠嚭锛岃嫢婧㈠嚭锛屾斁鍥炲湴锟�?鍐嶆杩涜璁＄畻
    
    // Instructon Decoder 鎸囦护璇戠爜
    wire [2:0] cmd_grp  = instruction[31:29];    //鍛戒护锟�?
    wire [2:0] cmd      = instruction[28:26];    //鍛戒护
    wire       arg1_typ = instruction[25];    //鏁版嵁1绫诲瀷
    wire [7:0] arg1     = instruction[24:17];    //鏁版嵁1
    wire       arg2_typ = instruction[16];    //鏁版嵁2绫诲瀷
    wire [7:0] arg2     = instruction[15: 8];    //鏁版嵁2
    wire [7:0] addr     = instruction[ 7: 0];    //鍦板潃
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
    //鑻ユ崲鎴恟eg鍨嬶紝杩樺緱鑰冭檻澶嶄綅銆佽祴鍒濓拷?锟絠nitial
    
    wire        is_trig        = (cmd_grp == `TRIG) && go;
    wire  [7:0] x_rad          = get_number(arg1_typ, arg1);
    wire        valid_out;
    wire  [7:0] sin_8bit;
    wire  [7:0] cos_8bit;

    reg         valid_in;
    reg         wait_trig;
    reg         trig_done;
    reg   [5:0] trig_sin_dest;
    reg   [5:0] trig_cos_dest;
    
    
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
        .valid_in    (valid_in ),
        .x_rad       (x_rad    ),      
        .valid_out   (valid_out),
        .sin_8bit    (sin_8bit ),   
        .cos_8bit    (cos_8bit )    
     );
     
    //reset楂樼數骞虫湁锟�?
    always @(posedge clk or posedge reset) begin
        if(reset) begin
            IP <= 8'b0;
            for(i=0;i<32;i=i+1)begin
                Reg[i] <= 8'b0;//瀵勫瓨鍣ㄥ垵濮嬪寲
            end
        end
        else if(clear_IP) IP <= 8'b0;
        
        else if (go) begin                   // 褰揅PU杩愯鍗曞厓杩愯鏍囧織浣嶄负1鏃讹紝杩愯ALU鍗曞厓
            if(IP < 255)                // 褰揑P灏忎簬255鏃讹紝IP鍔犱竴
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
                    s_word = 16'b0;//鍒濆鍖栵紝闃叉杩囧幓鍊煎鐜板湪浜х敓骞叉壈
                    case (cmd)
                        `UAD: word   = Reg[ cloc ] + cnum;
                        `SAD: s_word = $signed( Reg[ cloc ] ) + $signed( cnum ); 
                        `UMT: word   = Reg[ cloc ] * cnum;
                        `SMT: s_word = $signed( Reg[ cloc ] ) * $signed( cnum ); 
                        `AND: cnum   = Reg[ cloc ] & cnum;
                        `OR : cnum   = Reg[ cloc ] | cnum;
                        `XOR: cnum   = Reg[ cloc ] ^ cnum;//寮傛垨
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
                        `RFLAG[`OFLW] <= 1'b0;//閫昏緫杩愮畻涓嶆孩锟�?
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
                        default: cond = 0;//涓嶈烦锟�?
                    endcase
                    if (cond) IP<= addr;
                end
                
                `NOP:begin

                end//绌烘寚浠わ紵

                `CONV: begin
                    if (cmd == `CONV_EXEC) begin
                        Reg[addr] <= conv_result;
                        `RFLAG[`OFLW] <= conv_oflow;
                    end
                end
                
                `TRIG:begin
                    cnum = get_locaton(arg1_typ, arg1);
                    cloc = get_locaton(arg2_typ, arg2);
                    if(cmd == `SIN_COS) begin
                        Reg[cnum] <= sin_8bit;
                        Reg[cloc] <= cos_8bit;
                    end
                    //addr锟斤拷位锟斤拷锟斤拷住
                 end
//                `TRIG:begin
//                    if()
//                end

                /* `ATC: begin
                    if (`RFLAG[cmd]) IP<= addr;
                    `RFLAG[cmd] <= 0;//娓呴櫎鏍囧織锟�?
                end */
            endcase
        end
        //if (reset || clear_IP) IP<= 8'b0;    //澶嶄綅鎴栫數鑴慞C鍙戞竻闆惰鍙栨寚浠ゅ湴锟�?鏃讹紝灏嗚鍙栨寚浠ゅ湴锟�?娓呴浂
    end
    
    // 鍙傛暟杈撳叆涓烘暟锟�?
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
    
    // 鍙傛暟杈撳叆涓哄湴锟�?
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


