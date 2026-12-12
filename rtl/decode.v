// Milestone 2: ID stage + early branch resolution + 121-bit ID/EX register

module decode (
    input clk,
    input reset,
    input [31:0] instrD,
    input [31:0] PCPlus4D,
    input [4:0] WriteRegW,
    input WE3,
    input [31:0] ResultW,
    input [31:0] ALUOutM,
    input ForwardAD,
    input ForwardBD,
    input FlushE,

    output reg [31:0] RD1E,
    output reg [31:0] RD2E,
    output reg RegWriteE,
    output reg MemtoRegE,
    output reg MemWriteE,
    output reg [3:0] ALUControlE,
    output reg ALUSrcE,
    output reg RegDstE,
    output reg MACE,

    output JumpD,
    output [31:0] PCJumpD,
    output BranchD,
    output PCSrcD,
    output [31:0] PCBranchD,
    output [4:0] RsD,
    output [4:0] RtD,

    output reg [4:0] RsE,
    output reg [4:0] RtE,
    output reg [4:0] RdE,

    output reg [31:0] SignImmE

);


    
wire [5:0] Op;
wire [5:0] Funct;
wire RegWriteD;
wire MemtoRegD;
wire MemWriteD;
wire MACD;
wire [3:0] ALUControlD;
wire ALUSrcD;
wire RegDstD;
wire ZeroExtD;


assign Op = instrD[31:26];
assign Funct = instrD[5:0];
assign RsD = instrD[25:21];
assign RtD = instrD[20:16];
control_unit control_unit_0 (
    .Op(Op),
    .Funct(Funct),
    .RegWriteD(RegWriteD),
    .MemtoRegD(MemtoRegD),
    .MemWriteD(MemWriteD),
    .BranchD(BranchD),
    .ALUControlD(ALUControlD),
    .ALUSrcD(ALUSrcD),
    .RegDstD(RegDstD),
    .JumpD(JumpD),
    .ZeroExtD(ZeroExtD),
    .MACD(MACD)
);

wire [31:0] RD1;
wire [31:0] RD2;
register_file register_file_0 (
    .clk(clk),
    .A1(RsD),
    .A2(RtD),
    .A3(WriteRegW),
    .WD3(ResultW),
    .WE3(WE3),
    .RD1(RD1),
    .RD2(RD2)
);

wire [31:0] SignImmD;
sign_extend sign_extend_0 (
    .ZeroExtD(ZeroExtD),
    .ImmD(instrD[15:0]),
    .SignImmD(SignImmD)
);

wire [25:0] target;
assign target = instrD[25:0];
assign PCJumpD = {PCPlus4D[31:28],target,2'b00};

// Forwarding for the ID-stage branch comparator only.
// The EX operands are still captured from the register file; EX has its own muxes.
wire [31:0] EqIn1D, EqIn2D;
wire EqualD;
mux2 forwardA_D (.d0(RD1), .d1(ALUOutM), .s(ForwardAD), .y(EqIn1D));
mux2 forwardB_D (.d0(RD2), .d1(ALUOutM), .s(ForwardBD), .y(EqIn2D));
assign EqualD = (EqIn1D == EqIn2D);
assign PCSrcD = BranchD & EqualD;

// Branch target = PC + 4 + (sign-extended offset << 2).
wire [31:0] SignImmShiftD;
sl2 branch_shift (.a(SignImmD), .y(SignImmShiftD));
adder branch_add (.a(PCPlus4D), .b(SignImmShiftD), .y(PCBranchD));

// Async reset; synchronous flush inserts a bubble into EX.
// MACE must clear too, otherwise a flushed MAC could modify ACC.
always @(posedge clk or posedge reset) begin
    if (reset) begin
        RegWriteE   <= 1'b0;
        MemtoRegE   <= 1'b0;
        MemWriteE   <= 1'b0;
        MACE        <= 1'b0;
        ALUControlE <= 4'b0000;
        ALUSrcE     <= 1'b0;
        RegDstE     <= 1'b0;
        RsE         <= 5'd0;
        RtE         <= 5'd0;
        RdE         <= 5'd0;
        RD1E        <= 32'h00000000;
        RD2E        <= 32'h00000000;
        SignImmE    <= 32'h00000000;
    end else if (FlushE) begin
        RegWriteE   <= 1'b0;
        MemtoRegE   <= 1'b0;
        MemWriteE   <= 1'b0;
        MACE        <= 1'b0;
        ALUControlE <= 4'b0000;
        ALUSrcE     <= 1'b0;
        RegDstE     <= 1'b0;
        RsE         <= 5'd0;
        RtE         <= 5'd0;
        RdE         <= 5'd0;
        RD1E        <= 32'h00000000;
        RD2E        <= 32'h00000000;
        SignImmE    <= 32'h00000000;
    end else begin
        RegWriteE   <= RegWriteD;
        MemtoRegE   <= MemtoRegD;
        MemWriteE   <= MemWriteD;
        MACE        <= MACD;
        ALUControlE <= ALUControlD;
        ALUSrcE     <= ALUSrcD;
        RegDstE     <= RegDstD;
        RsE         <= RsD;
        RtE         <= RtD;
        RdE         <= instrD[15:11];
        RD1E        <= RD1;
        RD2E        <= RD2;
        SignImmE    <= SignImmD;
    end
end
endmodule
