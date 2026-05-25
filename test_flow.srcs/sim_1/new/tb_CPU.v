`timescale 1ns / 1ns

module tb_CPU();

reg clk;
reg reset;
reg RxD;

wire TxD;
wire run;

parameter BAUD_9600_BIT = 104167;  // 9600bps: 1/9600 = 104.167us = 104167ns
parameter CLK_PERIOD = 20;      // 12MHz clock period

task send_nibble_cmd;
    input [2:0] idx;       // 0~7
    input [3:0] data_nib;  // 4-bit nibble value
    reg [7:0] cmd;
begin
    case (idx)
        3'd0: cmd = {4'h1, data_nib};
        3'd1: cmd = {4'h2, data_nib};
        3'd2: cmd = {4'h3, data_nib};
        3'd3: cmd = {4'h4, data_nib};
        3'd4: cmd = {4'h5, data_nib};
        3'd5: cmd = {4'h6, data_nib};
        3'd6: cmd = {4'h7, data_nib};
        3'd7: cmd = {4'h8, data_nib};  // last nibble strobes wen=1
    endcase
    send_uart_byte(cmd);
end
endtask

task send_instruction;
    input [31:0] instr;
    reg [3:0] nib;
    integer n;
begin
    for (n = 0; n < 8; n = n + 1) begin
        nib = instr[4*n +: 4];
        send_nibble_cmd(n[2:0], nib);
    end
    send_uart_byte(8'h04);  // addr_add = 1
end
endtask

task send_uart_byte;
    input [7:0] data;
    integer i;
begin
    RxD = 1'b0;                 // start bit
    #BAUD_9600_BIT;
    for (i = 0; i < 8; i = i + 1) begin
        RxD = data[i];          // LSB first
        #BAUD_9600_BIT;
    end
    RxD = 1'b1;                 // stop bit
    #BAUD_9600_BIT;
end
endtask

initial begin
    clk   = 1'b1;
    reset = 1'b1;
    #200 reset = 1'b0;          
end

always #(CLK_PERIOD/2) clk = ~clk;

initial begin
//    $monitor("\n==================== REGISTER FILE ====================\n",
//             "R[00-07]=%8h %8h %8h %8h %8h %8h %8h %8h\n",
//              CPU_top_inst.uut_alu.Reg[0],
//              CPU_top_inst.uut_alu.Reg[1],
//              CPU_top_inst.uut_alu.Reg[2],
//              CPU_top_inst.uut_alu.Reg[3],
//              CPU_top_inst.uut_alu.Reg[4],
//              CPU_top_inst.uut_alu.Reg[5],
//              CPU_top_inst.uut_alu.Reg[6],
//              CPU_top_inst.uut_alu.Reg[7],
//             "R[08-15]=%8h %8h %8h %8h %8h %8h %8h %8h\n",
//              CPU_top_inst.uut_alu.Reg[8],
//              CPU_top_inst.uut_alu.Reg[9],
//              CPU_top_inst.uut_alu.Reg[10],
//              CPU_top_inst.uut_alu.Reg[11],
//              CPU_top_inst.uut_alu.Reg[12],
//              CPU_top_inst.uut_alu.Reg[13],
//              CPU_top_inst.uut_alu.Reg[14],
//              CPU_top_inst.uut_alu.Reg[15],
//             "R[16-23]=%8h %8h %8h %8h %8h %8h %8h %8h\n",
//              CPU_top_inst.uut_alu.Reg[16],
//              CPU_top_inst.uut_alu.Reg[17],
//              CPU_top_inst.uut_alu.Reg[18],
//              CPU_top_inst.uut_alu.Reg[19],
//              CPU_top_inst.uut_alu.Reg[20],
//              CPU_top_inst.uut_alu.Reg[21],
//              CPU_top_inst.uut_alu.Reg[22],
//              CPU_top_inst.uut_alu.Reg[23],
//             "R[24-31]=%8h %8h %8h %8h %8h %8h %8h %8h\n",
//              CPU_top_inst.uut_alu.Reg[24],
//              CPU_top_inst.uut_alu.Reg[25],
//              CPU_top_inst.uut_alu.Reg[26],
//              CPU_top_inst.uut_alu.Reg[27],
//              CPU_top_inst.uut_alu.Reg[28],
//              CPU_top_inst.uut_alu.Reg[29],
//              CPU_top_inst.uut_alu.Reg[30],
//              CPU_top_inst.uut_alu.Reg[31],
//             "=======================================================\n");
    RxD = 1'b1;                 // UART idle high
    #1000;                      // wait for stabilization
//    send_uart_byte(8'h01);      // clear_addr = 1

//    // MOV: arg1=SOURCE, arg2=DESTINATION
//    send_instruction(32'h623C4200);
//    send_instruction(32'h62000500);
//    send_instruction(32'h62020300);
//    send_instruction(32'h22010100);
//    send_instruction(32'h623d0000);
//    send_instruction(32'h40000005); 
//    send_uart_byte(8'h02);      // clear_IP = 1
//    send_uart_byte(8'h08);      // run = 1
//    #100000;
//    send_uart_byte(8'hA0);      
//    send_uart_byte(8'hF0);      

//    #2000000;

    // ============================================================
    // Test 1: Convolution â€? All-1s kernel on data 1..9
    // Expected: sum(1*1 + 1*2 + ... + 1*9) = 45 = 0x2D
    // ============================================================
//    $display("\n=== Convolution Test 1: All-1s Kernel ===");
    send_uart_byte(8'h01);      // clear_addr = 1
    // CONV_CLR
    send_instruction(32'h8C000000);
//    // CONV_LD_KERN: load 9 kernel values (all 1s)
    send_instruction(32'h80020000);  // kernel[0] = 1
    send_instruction(32'h80020100);  // kernel[1] = 1
    send_instruction(32'h80020200);  // kernel[2] = 1
    send_instruction(32'h80020300);  // kernel[3] = 1
    send_instruction(32'h80020400);  // kernel[4] = 1
    send_instruction(32'h80020500);  // kernel[5] = 1
    send_instruction(32'h80020600);  // kernel[6] = 1
    send_instruction(32'h80020700);  // kernel[7] = 1
    send_instruction(32'h80020800);  // kernel[8] = 1
    // CONV_LD_DATA: load 9 data values (1..9)
    send_instruction(32'h84020000);  // data[0] = 1
    send_instruction(32'h84040100);  // data[1] = 2
    send_instruction(32'h84060200);  // data[2] = 3
    send_instruction(32'h84080300);  // data[3] = 4
    send_instruction(32'h840a0400);  // data[4] = 5
    send_instruction(32'h840c0500);  // data[5] = 6
    send_instruction(32'h840e0600);  // data[6] = 7
    send_instruction(32'h84100700);  // data[7] = 8
    send_instruction(32'h84120800);  // data[8] = 9
    // CONV_EXEC R5
    send_instruction(32'h88000005);
    // MOV R5 -> R30 (Rdout)
    send_instruction(32'h623D0500);
    // NOP
    send_instruction(32'h00000000);
    // Run
    send_uart_byte(8'h02);      // clear_IP = 1
    send_uart_byte(8'h08);      // run = 1
    #500000;
    send_uart_byte(8'hA0);      // read Rdout
    send_uart_byte(8'hF0);
//    #500000;
//    $display("Conv Test 1: Expected Rdout = 0x2D (45)");

    // ============================================================
    // Test 2: Convolution â€? Overflow test (0xFF kernel, 0xFF data)
    // 9 * 255 * 255 = 585225 > 255, oflow=1, result = 585225 & 0xFF = 9
    // ============================================================
//    $display("\n=== Convolution Test 2: Overflow ===");
//    send_uart_byte(8'h01);      // clear_addr = 1
//    // CONV_CLR
//    send_instruction(32'h8C000000);
//    // CONV_LD_KERN: load 9 kernel values (all 0xFF)
//    send_instruction(32'h81FE0000);  // kernel[0] = 0xFF
//    send_instruction(32'h81FE0100);  // kernel[1] = 0xFF
//    send_instruction(32'h81FE0200);  // kernel[2] = 0xFF
//    send_instruction(32'h81FE0300);  // kernel[3] = 0xFF
//    send_instruction(32'h81FE0400);  // kernel[4] = 0xFF
//    send_instruction(32'h81FE0500);  // kernel[5] = 0xFF
//    send_instruction(32'h81FE0600);  // kernel[6] = 0xFF
//    send_instruction(32'h81FE0700);  // kernel[7] = 0xFF
//    send_instruction(32'h81FE0800);  // kernel[8] = 0xFF
//    // CONV_LD_DATA: load 9 data values (all 0xFF)
//    send_instruction(32'h85FE0000);  // data[0] = 0xFF
//    send_instruction(32'h85FE0100);  // data[1] = 0xFF
//    send_instruction(32'h85FE0200);  // data[2] = 0xFF
//    send_instruction(32'h85FE0300);  // data[3] = 0xFF
//    send_instruction(32'h85FE0400);  // data[4] = 0xFF
//    send_instruction(32'h85FE0500);  // data[5] = 0xFF
//    send_instruction(32'h85FE0600);  // data[6] = 0xFF
//    send_instruction(32'h85FE0700);  // data[7] = 0xFF
//    send_instruction(32'h85FE0800);  // data[8] = 0xFF
//    // CONV_EXEC R6
//    send_instruction(32'h88000006);
//    // MOV R6 -> R30 (Rdout)
//    send_instruction(32'h623D0600);
//    // NOP
//    send_instruction(32'h00000000);
//    // Run
//    send_uart_byte(8'h02);      // clear_IP = 1
//    send_uart_byte(8'h08);      // run = 1
//    #500000;
//    send_uart_byte(8'hA0);      // read Rdout
//    send_uart_byte(8'hF0);
//    #500000;
//    $display("Conv Test 2: Expected Rdout = 0x09 (585225 & 0xFF), Rflag[OFLW] = 1");

//    $display("\n=== All Tests Complete ===");
//    $display("Test 1 (Conv All-1s): Expected Rdout = 0x2D (45)");
//    $display("Test 2 (Conv Overflow): Expected Rdout = 0x09, OFLW=1");
//    send_uart_byte(8'h01);      // clear_addr = 1
//    send_instruction(32'hA0000000); //EXEC
//    send_instruction(32'hA6030200); //SIN_COS
//    send_uart_byte(8'h02);      // clear_IP = 1     
//    send_uart_byte(8'h08);      // run = 1          
//    #500000;                                        
//    send_uart_byte(8'hA0);      // read Rdout       
//    send_uart_byte(8'hF0);                          
    
    
    
    
    $stop;
end
// UART receive monitor
always @(posedge CPU_top_inst.uut_pc_uart_reg.RxD_data_ready_d) begin
    $display("[UART RX] time=%0t ns, GPout = 0x%02h", $time,
             CPU_top_inst.uut_pc_uart_reg.GPout);
end

reg [2:0] txd_sync;
always @(posedge clk) txd_sync <= {txd_sync[1:0], CPU_top_inst.TxD};

reg txd_prev;
always @(posedge clk) txd_prev <= CPU_top_inst.TxD;

wire txd_start_bit = txd_prev && !CPU_top_inst.TxD;

reg [3:0]  tx_bit_cnt;
reg [7:0]  tx_captured;
reg        tx_capturing;

always @(posedge clk) begin
    if (txd_start_bit && !tx_capturing) begin
        tx_capturing <= 1'b1;
        tx_bit_cnt   <= 4'd0;
        tx_captured  <= 8'h00;
    end
    else if (tx_capturing) begin

    end
end

// Simple TxD activity monitor
always @(negedge CPU_top_inst.TxD) begin
    if ($time > 1000)
        $display("[UART TX] Start bit detected at time=%0t ns", $time);
end

CPU_top  CPU_top_inst(
    .clk   (clk),
    .reset (reset),
    .RxD   (RxD),
    .TxD   (TxD),
    .run   (run)
);

endmodule
