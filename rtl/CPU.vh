// Command Group
`define NOP 3'b000
`define JMP 3'b010
`define MOV 3'b011
`define ACC 3'b001
`define CONV 3'b100//CONV
`define TRIG 3'b101

// Command (JMP)
`define UNC 3'b000
`define EQ  3'b010
`define ULT 3'b100
`define SLT 3'b101
`define ULE 3'b110
`define SLE 3'b111

// Command (MOV)
`define PUR 3'b000
`define SHL 3'b001
`define SHR 3'b010

// Command (ACC)
`define UAD 3'b000
`define SAD 3'b001
`define UMT 3'b010
`define SMT 3'b011
`define AND 3'b100
`define OR  3'b101
`define XOR 3'b110
`define NOT 3'b111

// Command (CONV)
`define CONV_LD_KERN 3'b000
`define CONV_LD_DATA 3'b001
`define CONV_EXEC    3'b010
`define CONV_CLR     3'b011

// Command (TRIG)
`define SIN_COS 3'b001
`define TRIG_EXEC 3'b000
// Argument Type
`define NUM 1'b0
`define REG 1'b1

// Zeros
`define N8  8'd0
`define N10 10'd0

// Special Registers (8-bit version for instructions only)
`define DOUT 8'd30
`define FLAG 8'd31

// Bits in Special Registers
`define SHFT 3'd1
`define OFLW 3'd0

