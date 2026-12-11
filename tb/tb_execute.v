`timescale 1ns/1ps

// testbench for execute: ALU ops, forwarding on SrcA / SrcB (00, 01, 10),
// sw data forwarding while ALUSrcE = 1, mac with acc = 0 / 1, and MACE = 0

module tb_execute;
    reg clk, reset;
    reg [31:0] RD1E, RD2E, SignImmE, ALUOutM, ResultW;
    reg [4:0] RtE, RdE;
    reg [3:0] ALUControlE;
    reg ALUSrcE, RegDstE, MACE;
    reg [1:0] ForwardAE, ForwardBE;
    wire [31:0] ALUOutE, WriteDataE;
    wire [4:0] WriteRegE;

    execute uut (
        .clk(clk), .reset(reset),
        .RD1E(RD1E), .RD2E(RD2E), .SignImmE(SignImmE),
        .RtE(RtE), .RdE(RdE),
        .ALUControlE(ALUControlE), .ALUSrcE(ALUSrcE), .RegDstE(RegDstE), .MACE(MACE),
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .ALUOutM(ALUOutM), .ResultW(ResultW),
        .ALUOutE(ALUOutE), .WriteDataE(WriteDataE), .WriteRegE(WriteRegE)
    );

    integer errors = 0;

    always #5 clk = ~clk;

    // inputs are set right after a falling edge, checked 1 ns later,
    // then the task waits for the next falling edge (one rising edge in between)
    task check;
        input [8*24-1:0] name;
        input [31:0] exp_out;
        input [4:0] exp_reg;
        begin
            #1;
            if (ALUOutE !== exp_out || WriteRegE !== exp_reg) begin
                $display("FAIL: %0s -> ALUOut=%h WriteReg=%0d, expected %h %0d",
                         name, ALUOutE, WriteRegE, exp_out, exp_reg);
                errors = errors + 1;
            end else
                $display("PASS: %0s -> ALUOut=%h WriteReg=%0d", name, ALUOutE, WriteRegE);
            @(negedge clk);
        end
    endtask

    task check_wd;
        input [31:0] expected;
        begin
            if (WriteDataE !== expected) begin
                $display("FAIL: WriteDataE = %h, expected %h", WriteDataE, expected);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("waves/vcd/execute.vcd");
        $dumpvars(0, tb_execute);

        clk = 0; reset = 1; MACE = 0;
        ForwardAE = 2'b00; ForwardBE = 2'b00; ALUOutM = 32'hAAAAAAAA; ResultW = 32'hBBBBBBBB;
        RD1E = 0; RD2E = 0; SignImmE = 0; RtE = 0; RdE = 0;
        ALUControlE = 4'b0010; ALUSrcE = 0; RegDstE = 0;
        #12 reset = 0;
        @(negedge clk);

        // add $t2, $t0, $t1 (01095020), no forwarding
        RD1E = 5; RD2E = 10; SignImmE = 32'h00005020; RtE = 9; RdE = 10;
        ALUControlE = 4'b0010; ALUSrcE = 0; RegDstE = 1;
        check("add", 15, 10);

        // sll $t7, $t1, 2 (00097880), shamt from SignImmE[10:6]
        RD1E = 0; RD2E = 10; SignImmE = 32'h00007880; RtE = 9; RdE = 15;
        ALUControlE = 4'b1000; ALUSrcE = 0; RegDstE = 1;
        check("sll", 40, 15);

        // sra $s1, $t1, 1 (00098843)
        RD1E = 0; RD2E = 32'h80000010; SignImmE = 32'hFFFF8843; RtE = 9; RdE = 17;
        ALUControlE = 4'b1010; ALUSrcE = 0; RegDstE = 1;
        check("sra", 32'hC0000008, 17);

        // addi $t1, $0, -16 (2009fff0)
        RD1E = 0; RD2E = 0; SignImmE = 32'hFFFFFFF0; RtE = 9; RdE = 31;
        ALUControlE = 4'b0010; ALUSrcE = 1; RegDstE = 0;
        check("addi", 32'hFFFFFFF0, 9);

        // add $t2, $t0, $t1 with stale register values:
        // ForwardAE = 10 takes ALUOutM, ForwardBE = 01 takes ResultW
        RD1E = 32'h11111111; RD2E = 32'h22222222; SignImmE = 32'h00005020; RtE = 9; RdE = 10;
        ALUControlE = 4'b0010; ALUSrcE = 0; RegDstE = 1;
        ALUOutM = 5; ResultW = 15;
        ForwardAE = 2'b10; ForwardBE = 2'b01;
        check("add fwd A=10 B=01", 20, 10);

        ForwardAE = 2'b01; ForwardBE = 2'b10;
        check("add fwd A=01 B=10", 20, 10);

        // sub $t3, $t1, $t0 with no forwarding, the register values are used
        RD1E = 15; RD2E = 5; SignImmE = 32'h00005822; RtE = 8; RdE = 11;
        ALUControlE = 4'b0110; ForwardAE = 2'b00; ForwardBE = 2'b00;
        check("sub fwd 00", 10, 11);

        // sw $t2, 0($0) right after add $t2: the store data comes from ALUOutM
        // through the B forwarding mux, while SrcB is the immediate (ALUSrcE = 1)
        RD1E = 0; RD2E = 32'hDEAD0000; SignImmE = 0; RtE = 10; RdE = 0;
        ALUControlE = 4'b0010; ALUSrcE = 1; RegDstE = 0;
        ALUOutM = 20; ForwardAE = 2'b00; ForwardBE = 2'b10;
        #1 check_wd(20);
        check("sw address", 0, 10);

        ForwardBE = 2'b01; ResultW = 32'h55;
        #1 check_wd(32'h55);
        check("sw address", 0, 10);

        // mac $s5, $t0, $t1, 0 (7109a830): ACC = 5*15 = 75, rd = $s5 (21)
        RD1E = 5; RD2E = 15; SignImmE = 32'hFFFFA830; RtE = 9; RdE = 21;
        ALUControlE = 4'b0010; ALUSrcE = 0; RegDstE = 1; MACE = 1;
        ForwardAE = 2'b00; ForwardBE = 2'b00;
        check("mac acc=0 5*15", 75, 21);

        // mac $s5, $t0, $s1, 1 (7111a870): ACC = 75 + 5*7 = 110, $s1 forwarded from ALUOutM
        RD1E = 5; RD2E = 0; SignImmE = 32'hFFFFA870; RtE = 17; RdE = 21;
        ALUOutM = 7; ForwardBE = 2'b10;
        check("mac acc=1 75+5*7", 110, 21);

        // mac $0, $t0, $s4, 1 with a negative operand: 110 + 4*(-1) = 106
        RD1E = 4; RD2E = 32'hFFFFFFFF; SignImmE = 32'h00000070; RtE = 20; RdE = 0;
        ForwardBE = 2'b00;
        check("mac acc=1 4*(-1)", 106, 0);

        // add after the mac (MACE = 0): ALU result again, ACC keeps 106
        RD1E = 106; RD2E = 5; SignImmE = 32'h0000b020; RtE = 8; RdE = 22;
        ALUControlE = 4'b0010; MACE = 0;
        check("add with MACE=0", 111, 22);
        if (uut.mac_unit_0.ACC !== 106) begin
            $display("FAIL: ACC = %0d, expected 106", uut.mac_unit_0.ACC); errors = errors + 1;
        end

        // next mac with acc = 1 continues from 106
        RD1E = 2; RD2E = 3; SignImmE = 32'h00000070; RtE = 9; RdE = 16; MACE = 1;
        check("mac acc=1 106+2*3", 112, 16);

        if (errors == 0) $display("tb_execute: ALL TESTS PASSED");
        else $display("tb_execute: %0d TESTS FAILED", errors);
        $finish;
    end
endmodule
