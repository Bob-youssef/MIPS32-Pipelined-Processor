// Top-Level 5-Stage Pipelined MIPS32 Processor (Milestone 2: Hazards + Early Branch + MAC)
// Stages: IF -> IF/ID -> ID (+ Early Branch & ID/EX in decode) -> EX (+ Forwarding & MAC) -> EX/MEM -> MEM -> MEM/WB -> WB
// Hazard Unit: Full EX/ID forwarding, load-use & branch stalling, and branch/jump flushing (Harris & Harris Fig. 7.58)
// Inputs: clk, reset

module mips (
    input clk,
    input reset
);

    // IF stage signals
    wire [31:0] PCF, PCPlus4F, PCBrNext, PCNext, InstrF;
    wire        FlushD;

    // ID stage signals
    wire [31:0] InstrD, PCPlus4D, PCJumpD, PCBranchD;
    wire [4:0]  RsD, RtD;
    wire        JumpD, BranchD, PCSrcD;

    // EX stage signals
    wire [31:0] RD1E, RD2E, SignImmE;
    wire [4:0]  RsE, RtE, RdE, WriteRegE;
    wire [3:0]  ALUControlE;
    wire        RegWriteE, MemtoRegE, MemWriteE, ALUSrcE, RegDstE, MACE;
    wire [31:0] ALUOutE, WriteDataE;

    // MEM stage signals
    wire        RegWriteM, MemtoRegM, MemWriteM;
    wire [31:0] ALUOutM, WriteDataM, ReadDataM;
    wire [4:0]  WriteRegM;

    // WB stage signals
    wire        RegWriteW, MemtoRegW;
    wire [31:0] ALUOutW, ReadDataW, ResultW;
    wire [4:0]  WriteRegW;

    // Hazard unit signals
    wire [1:0]  ForwardAE, ForwardBE;
    wire        ForwardAD, ForwardBD;
    wire        StallF, StallD, FlushE;

    // Flush wrongly fetched IF instruction on taken branch or jump in ID
    // (if_id gives StallD priority over FlushD so a stalled beq never flushes itself)
    assign FlushD = PCSrcD | JumpD;

    // IF stage (early branch and jump resolved in ID stage)
    mux2 pcbrmux (
        .d0(PCPlus4F),
        .d1(PCBranchD),
        .s(PCSrcD),
        .y(PCBrNext)
    );

    mux2 pcmux (
        .d0(PCBrNext),
        .d1(PCJumpD),
        .s(JumpD),
        .y(PCNext)
    );

    pc_reg pc_reg_0 (
        .clk(clk),
        .reset(reset),
        .StallF(StallF),
        .PCNext(PCNext),
        .PCF(PCF)
    );

    adder pcadd1 (
        .a(PCF),
        .b(32'd4),
        .y(PCPlus4F)
    );

    imem imem1 (
        .a(PCF),
        .rd(InstrF)
    );

    // IF/ID pipeline register (64-bit, EN=!StallD, sync FlushD)
    if_id if_id_0 (
        .clk(clk),
        .reset(reset),
        .StallD(StallD),
        .FlushD(FlushD),
        .InstrF(InstrF),
        .PCPlus4F(PCPlus4F),
        .InstrD(InstrD),
        .PCPlus4D(PCPlus4D)
    );

    // ID stage + early branch comparator/adder + 121-bit ID/EX pipeline register
    decode decode_0 (
        .clk(clk),
        .reset(reset),
        .instrD(InstrD),
        .PCPlus4D(PCPlus4D),
        .WriteRegW(WriteRegW),
        .WE3(RegWriteW),
        .ResultW(ResultW),
        .ALUOutM(ALUOutM),
        .ForwardAD(ForwardAD),
        .ForwardBD(ForwardBD),
        .FlushE(FlushE),
        .RD1E(RD1E),
        .RD2E(RD2E),
        .RegWriteE(RegWriteE),
        .MemtoRegE(MemtoRegE),
        .MemWriteE(MemWriteE),
        .ALUControlE(ALUControlE),
        .ALUSrcE(ALUSrcE),
        .RegDstE(RegDstE),
        .MACE(MACE),
        .JumpD(JumpD),
        .PCJumpD(PCJumpD),
        .BranchD(BranchD),
        .PCSrcD(PCSrcD),
        .PCBranchD(PCBranchD),
        .RsD(RsD),
        .RtD(RtD),
        .RsE(RsE),
        .RtE(RtE),
        .RdE(RdE),
        .SignImmE(SignImmE)
    );

    // EX stage (forwarding muxes + parallel ALU & MAC unit + result mux)
    execute execute_0 (
        .clk(clk),
        .reset(reset),
        .RD1E(RD1E),
        .RD2E(RD2E),
        .SignImmE(SignImmE),
        .RtE(RtE),
        .RdE(RdE),
        .ALUControlE(ALUControlE),
        .ALUSrcE(ALUSrcE),
        .RegDstE(RegDstE),
        .MACE(MACE),
        .ForwardAE(ForwardAE),
        .ForwardBE(ForwardBE),
        .ALUOutM(ALUOutM),
        .ResultW(ResultW),
        .ALUOutE(ALUOutE),
        .WriteDataE(WriteDataE),
        .WriteRegE(WriteRegE)
    );

    // EX/MEM pipeline register (72-bit)
    ex_mem ex_mem_0 (
        .clk(clk),
        .reset(reset),
        .RegWriteE(RegWriteE),
        .MemtoRegE(MemtoRegE),
        .MemWriteE(MemWriteE),
        .ALUOutE(ALUOutE),
        .WriteDataE(WriteDataE),
        .WriteRegE(WriteRegE),
        .RegWriteM(RegWriteM),
        .MemtoRegM(MemtoRegM),
        .MemWriteM(MemWriteM),
        .ALUOutM(ALUOutM),
        .WriteDataM(WriteDataM),
        .WriteRegM(WriteRegM)
    );

    // MEM stage (data memory)
    dmem dmem1 (
        .clk(clk),
        .we(MemWriteM),
        .a(ALUOutM),
        .wd(WriteDataM),
        .rd(ReadDataM)
    );

    // MEM/WB pipeline register (71-bit, unchanged from Milestone 1)
    mem_wb mem_wb_0 (
        .clk(clk),
        .reset(reset),
        .RegWriteM(RegWriteM),
        .MemtoRegM(MemtoRegM),
        .ALUOutM(ALUOutM),
        .ReadDataM(ReadDataM),
        .WriteRegM(WriteRegM),
        .RegWriteW(RegWriteW),
        .MemtoRegW(MemtoRegW),
        .ALUOutW(ALUOutW),
        .ReadDataW(ReadDataW),
        .WriteRegW(WriteRegW)
    );

    // WB stage
    mux2 resmux (
        .d0(ALUOutW),
        .d1(ReadDataW),
        .s(MemtoRegW),
        .y(ResultW)
    );

    // Combinational Hazard Unit (Fig. 7.58)
    hazard_unit hazard_unit_0 (
        .RsD(RsD),
        .RtD(RtD),
        .RsE(RsE),
        .RtE(RtE),
        .WriteRegE(WriteRegE),
        .WriteRegM(WriteRegM),
        .WriteRegW(WriteRegW),
        .RegWriteE(RegWriteE),
        .RegWriteM(RegWriteM),
        .RegWriteW(RegWriteW),
        .MemtoRegE(MemtoRegE),
        .MemtoRegM(MemtoRegM),
        .BranchD(BranchD),
        .ForwardAE(ForwardAE),
        .ForwardBE(ForwardBE),
        .ForwardAD(ForwardAD),
        .ForwardBD(ForwardBD),
        .StallF(StallF),
        .StallD(StallD),
        .FlushE(FlushE)
    );

endmodule
