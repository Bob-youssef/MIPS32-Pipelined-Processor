// Execute stage: forwarding muxes, ALUSrc mux, ALU and MAC unit in parallel, RegDst mux.
// The branch adder moved to the ID stage in Milestone 2.
// inputs:  clk, reset, RD1E, RD2E, SignImmE, RtE, RdE, ALUControlE, ALUSrcE, RegDstE, MACE (from decode),
//          ForwardAE, ForwardBE (from hazard_unit), ALUOutM, ResultW (forwarded values)
// outputs: ALUOutE (ALU or MAC result), WriteDataE, WriteRegE

module execute (
    input clk, reset,
    input [31:0] RD1E, RD2E, SignImmE,
    input [4:0] RtE, RdE,
    input [3:0] ALUControlE,
    input ALUSrcE, RegDstE, MACE,
    input [1:0] ForwardAE, ForwardBE,
    input [31:0] ALUOutM, ResultW,
    output [31:0] ALUOutE,
    output [31:0] WriteDataE,
    output [4:0] WriteRegE
);

wire [31:0] SrcAE, SrcBE, ALUResultE, MACResultE;
wire [4:0] shamtE;
wire ZeroE;
wire AccE;

assign shamtE = SignImmE[10:6];
assign AccE = SignImmE[6];

mux3 fwdamux (.d0(RD1E), .d1(ResultW), .d2(ALUOutM), .s(ForwardAE), .y(SrcAE));
mux3 fwdbmux (.d0(RD2E), .d1(ResultW), .d2(ALUOutM), .s(ForwardBE), .y(WriteDataE));

mux2 srcbmux (.d0(WriteDataE), .d1(SignImmE), .s(ALUSrcE), .y(SrcBE));

alu alu_0 (
    .SrcAE(SrcAE),
    .SrcBE(SrcBE),
    .ALUControlE(ALUControlE),
    .shamtE(shamtE),
    .ALUOutE(ALUResultE),
    .ZeroE(ZeroE)
);

mac_unit mac_unit_0 (
    .clk(clk),
    .reset(reset),
    .MACE(MACE),
    .AccE(AccE),
    .SrcAE(SrcAE),
    .SrcBE(SrcBE),
    .MACResult(MACResultE)
);

mux2 macmux (.d0(ALUResultE), .d1(MACResultE), .s(MACE), .y(ALUOutE));

mux2 #(5) wrmux (.d0(RtE), .d1(RdE), .s(RegDstE), .y(WriteRegE));

endmodule
