`timescale 1ns/1ps

module tb_hazard_unit;
    reg [4:0] RsD, RtD, RsE, RtE, WriteRegE, WriteRegM, WriteRegW;
    reg RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM, BranchD;
    wire [1:0] ForwardAE, ForwardBE;
    wire ForwardAD, ForwardBD, StallF, StallD, FlushE;

    integer errors;

    hazard_unit uut (
        .RsD(RsD), .RtD(RtD), .RsE(RsE), .RtE(RtE),
        .WriteRegE(WriteRegE), .WriteRegM(WriteRegM), .WriteRegW(WriteRegW),
        .RegWriteE(RegWriteE), .RegWriteM(RegWriteM), .RegWriteW(RegWriteW),
        .MemtoRegE(MemtoRegE), .MemtoRegM(MemtoRegM), .BranchD(BranchD),
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .ForwardAD(ForwardAD), .ForwardBD(ForwardBD),
        .StallF(StallF), .StallD(StallD), .FlushE(FlushE)
    );

    initial begin
        $dumpfile("waves/vcd/hazard_unit_waves.vcd");
        $dumpvars(0, tb_hazard_unit);
        errors = 0;

        // 1. no hazard
        RsD = 5'd1; RtD = 5'd2; RsE = 5'd3; RtE = 5'd4;
        WriteRegE = 5'd5; WriteRegM = 5'd6; WriteRegW = 5'd7;
        RegWriteE = 0; RegWriteM = 0; RegWriteW = 0;
        MemtoRegE = 0; MemtoRegM = 0; BranchD = 0;
        #10;
        if (ForwardAE !== 2'b00 || ForwardBE !== 2'b00 || ForwardAD !== 0 || ForwardBD !== 0 ||
            StallF !== 0 || StallD !== 0 || FlushE !== 0) begin
            $display("FAIL 1: no hazard"); errors = errors + 1;
        end

        // 2. EX/MEM forward on RsE (RAW 1 apart)
        RsE = 5'd8; WriteRegM = 5'd8; RegWriteM = 1;
        #10;
        if (ForwardAE !== 2'b10 || ForwardBE !== 2'b00 || StallF !== 0) begin
            $display("FAIL 2: MEM forward RsE"); errors = errors + 1;
        end

        // 3. EX/MEM forward on RtE (RAW 1 apart / store data)
        RsE = 5'd3; RtE = 5'd9; WriteRegM = 5'd9; RegWriteM = 1;
        #10;
        if (ForwardAE !== 2'b00 || ForwardBE !== 2'b10 || StallF !== 0) begin
            $display("FAIL 3: MEM forward RtE"); errors = errors + 1;
        end

        // 4. MEM/WB forward on RsE (RAW 2 apart)
        RegWriteM = 0; WriteRegM = 5'd6;
        RsE = 5'd8; RtE = 5'd4; WriteRegW = 5'd8; RegWriteW = 1;
        #10;
        if (ForwardAE !== 2'b01 || ForwardBE !== 2'b00 || StallF !== 0) begin
            $display("FAIL 4: WB forward RsE"); errors = errors + 1;
        end

        // 5. MEM/WB forward on RtE (RAW 2 apart)
        RsE = 5'd3; RtE = 5'd9; WriteRegW = 5'd9; RegWriteW = 1;
        #10;
        if (ForwardAE !== 2'b00 || ForwardBE !== 2'b01 || StallF !== 0) begin
            $display("FAIL 5: WB forward RtE"); errors = errors + 1;
        end

        // 6. double hazard: MEM must beat WB
        RsE = 5'd8; RtE = 5'd8;
        WriteRegM = 5'd8; RegWriteM = 1;
        WriteRegW = 5'd8; RegWriteW = 1;
        #10;
        if (ForwardAE !== 2'b10 || ForwardBE !== 2'b10) begin
            $display("FAIL 6: MEM priority over WB"); errors = errors + 1;
        end

        // 7. RegWrite = 0 must not forward even if regs match
        RegWriteM = 0; RegWriteW = 0;
        #10;
        if (ForwardAE !== 2'b00 || ForwardBE !== 2'b00) begin
            $display("FAIL 7: RegWrite=0 should not forward"); errors = errors + 1;
        end

        // 8. $zero must never forward or stall
        RsD = 5'd0; RtD = 5'd0; RsE = 5'd0; RtE = 5'd0;
        WriteRegE = 5'd0; WriteRegM = 5'd0; WriteRegW = 5'd0;
        RegWriteE = 1; RegWriteM = 1; RegWriteW = 1;
        MemtoRegE = 1; MemtoRegM = 1; BranchD = 1;
        #10;
        if (ForwardAE !== 2'b00 || ForwardBE !== 2'b00 || ForwardAD !== 0 || ForwardBD !== 0 ||
            StallF !== 0 || StallD !== 0 || FlushE !== 0) begin
            $display("FAIL 8: $zero must not forward or stall"); errors = errors + 1;
        end

        // reset inputs
        RsD = 5'd1; RtD = 5'd2; RsE = 5'd3; RtE = 5'd4;
        WriteRegE = 5'd5; WriteRegM = 5'd6; WriteRegW = 5'd7;
        RegWriteE = 0; RegWriteM = 0; RegWriteW = 0;
        MemtoRegE = 0; MemtoRegM = 0; BranchD = 0;

        // 9. load-use stall on RsD (lw -> add)
        RsD = 5'd10; RtE = 5'd10; MemtoRegE = 1;
        #10;
        if (StallF !== 1 || StallD !== 1 || FlushE !== 1) begin
            $display("FAIL 9: load-use RsD"); errors = errors + 1;
        end

        // 10. load-use stall on RtD (lw -> mac)
        RsD = 5'd1; RtD = 5'd11; RtE = 5'd11; MemtoRegE = 1;
        #10;
        if (StallF !== 1 || StallD !== 1 || FlushE !== 1) begin
            $display("FAIL 10: load-use RtD"); errors = errors + 1;
        end

        // 11. beq 2 after ALU on RsD (ForwardAD=1, no stall)
        MemtoRegE = 0; RtE = 5'd4; RtD = 5'd2;
        BranchD = 1; RsD = 5'd8; WriteRegM = 5'd8; RegWriteM = 1; MemtoRegM = 0;
        #10;
        if (ForwardAD !== 1 || ForwardBD !== 0 || StallF !== 0 || StallD !== 0 || FlushE !== 0) begin
            $display("FAIL 11: beq ForwardAD"); errors = errors + 1;
        end

        // 12. beq 2 after ALU on RtD (ForwardBD=1, no stall)
        RsD = 5'd1; RtD = 5'd9; WriteRegM = 5'd9; RegWriteM = 1; MemtoRegM = 0;
        #10;
        if (ForwardAD !== 0 || ForwardBD !== 1 || StallF !== 0 || StallD !== 0 || FlushE !== 0) begin
            $display("FAIL 12: beq ForwardBD"); errors = errors + 1;
        end

        // 13. beq right after ALU (1 stall)
        RegWriteM = 0; WriteRegM = 5'd6;
        BranchD = 1; RsD = 5'd8; RtD = 5'd2; WriteRegE = 5'd8; RegWriteE = 1;
        #10;
        if (StallF !== 1 || StallD !== 1 || FlushE !== 1) begin
            $display("FAIL 13: beq after ALU"); errors = errors + 1;
        end

        // 14. beq right after lw - cycle 1 (lw in EX)
        BranchD = 1; RsD = 5'd1; RtD = 5'd12;
        RtE = 5'd12; WriteRegE = 5'd12; RegWriteE = 1; MemtoRegE = 1;
        #10;
        if (StallF !== 1 || StallD !== 1 || FlushE !== 1) begin
            $display("FAIL 14: beq after lw (EX)"); errors = errors + 1;
        end

        // 15. beq after lw - cycle 2 or 1 instr apart (lw in MEM)
        RegWriteE = 0; MemtoRegE = 0; RtE = 5'd4; WriteRegE = 5'd5;
        BranchD = 1; RsD = 5'd12; RtD = 5'd2; WriteRegM = 5'd12; RegWriteM = 1; MemtoRegM = 1;
        #10;
        if (StallF !== 1 || StallD !== 1 || FlushE !== 1) begin
            $display("FAIL 15: beq after lw (MEM)"); errors = errors + 1;
        end

        // 16. lw in MEM without BranchD must not stall
        BranchD = 0;
        #10;
        if (StallF !== 0 || StallD !== 0 || FlushE !== 0) begin
            $display("FAIL 16: MemtoRegM without BranchD"); errors = errors + 1;
        end

        if (errors == 0)
            $display("tb_hazard_unit PASSED");
        else
            $display("tb_hazard_unit FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
