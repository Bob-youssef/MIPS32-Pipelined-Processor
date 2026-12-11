// Main decoder and ALU decoder for all 18 MIPS instructions (including MAC) + nop
// inputs: Op, Funct
// outputs: RegWriteD, MemtoRegD, MemWriteD, BranchD, ALUControlD, ALUSrcD, RegDstD, JumpD, ZeroExtD, MACD

module control_unit (
    input [5:0] Op,
    input [5:0] Funct,
    output RegWriteD,
    output MemtoRegD,
    output MemWriteD,
    output BranchD,
    output reg [3:0] ALUControlD,
    output ALUSrcD,
    output RegDstD,
    output JumpD,
    output ZeroExtD,
    output MACD
);


wire [2:0] ALUOp;
reg [11:0] control_signals;
assign {RegWriteD, RegDstD, ALUSrcD, BranchD, MemWriteD, MemtoRegD, JumpD, ZeroExtD, ALUOp, MACD} = control_signals;


always @(*) begin
    case (Op) 
        6'b000_000 : control_signals = 12'b11000000_010_0; // all R type
        6'b100_011 : control_signals = 12'b10100100_000_0; // lw
        6'b101_011 : control_signals = 12'b00101000_000_0; // sw 
        6'b000_100 : control_signals = 12'b00010000_001_0; // beq 
        6'b001_000 : control_signals = 12'b10100000_000_0; // addi
        6'b001_100 : control_signals = 12'b10100001_011_0; // andi 
        6'b001_101 : control_signals = 12'b10100001_100_0; // ori 
        6'b001_110 : control_signals = 12'b10100001_101_0; // xori 
        6'b000_010 : control_signals = 12'b00000010_000_0; // j 
        6'b011_100 : control_signals = 12'b11000000_000_1; // mac
        default : control_signals = 12'b0;
    endcase
end


always @(*) begin
    case (ALUOp)
        3'b000: ALUControlD = 4'b0010; // ADD (also unused for MAC)
        3'b001: ALUControlD = 4'b0110; // SUB
        3'b011: ALUControlD = 4'b0000; // AND
        3'b100: ALUControlD = 4'b0001; // OR
        3'b101: ALUControlD = 4'b0100; // XOR
        3'b010: begin
            case (Funct)
                6'b100000: ALUControlD = 4'b0010; // ADD
                6'b100010: ALUControlD = 4'b0110; // SUB
                6'b100100: ALUControlD = 4'b0000; // AND
                6'b100101: ALUControlD = 4'b0001; // OR
                6'b100110: ALUControlD = 4'b0100; // XOR
                6'b100111: ALUControlD = 4'b0011; // NOR
                6'b000000: ALUControlD = 4'b1000; // SLL / NOP
                6'b000010: ALUControlD = 4'b1001; // SRL
                6'b000011: ALUControlD = 4'b1010; // SRA
                default:   ALUControlD = 4'b0000;
            endcase
        end
        default: ALUControlD = 4'b0000;
    endcase
end

endmodule
