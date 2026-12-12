
`timescale 1ns / 1ps

module decode_tb;

    reg clk;
    reg reset;
    reg [31:0] instrD;
    reg [31:0] PCPlus4D;
    reg [4:0] WriteRegW;
    reg WE3;
    reg [31:0] ResultW, ALUOutM;
    reg ForwardAD, ForwardBD, FlushE;

    wire [31:0] RD1E, RD2E;
    wire RegWriteE, MemtoRegE, MemWriteE, MACE;
    wire [3:0] ALUControlE;
    wire ALUSrcE, RegDstE;
    wire JumpD, BranchD, PCSrcD;
    wire [31:0] PCJumpD, PCBranchD;
    wire [4:0] RsD, RtD;
    wire [4:0] RsE, RtE, RdE;
    wire [31:0] SignImmE;

    integer errors;

    // Device under test
    decode dut (
        .clk(clk),
        .reset(reset),
        .instrD(instrD),
        .PCPlus4D(PCPlus4D),
        .WriteRegW(WriteRegW),
        .WE3(WE3),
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
        .MACE(MACE),
        .ALUControlE(ALUControlE),
        .ALUSrcE(ALUSrcE),
        .RegDstE(RegDstE),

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

    // 10 ns clock period
    always #5 clk = ~clk;

    // Check an output against its expected value
    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [8*40-1:0] test_name;
        begin
            if (actual !== expected) begin
                $display("FAIL: %0s | Expected=%h, Actual=%h",
                         test_name, expected, actual);
                errors = errors + 1;
            end
            else
                $display("PASS: %0s", test_name);
        end
    endtask

    // Apply an instruction and wait until it reaches EX
    task apply_instruction;
        input [31:0] instruction;
        input [31:0] pc;
        begin
            @(negedge clk);
            #1;
            instrD = instruction;
            PCPlus4D = pc;

            // Allow combinational decode to settle
            #1;

            // ID/EX captures values on rising edge
            @(posedge clk);
            #1;
        end
    endtask

    initial begin

        $dumpfile("waves/vcd/decode_waves.vcd");
        $dumpvars(0, decode_tb);

        // Initialize
        clk = 0;
        reset = 1;
        instrD = 0;
        PCPlus4D = 0;
        WriteRegW = 0;
        WE3 = 0;
        ResultW = 0;
        ALUOutM = 0;
        ForwardAD = 0;
        ForwardBD = 0;
        FlushE = 0;
        errors = 0;

        $display("\n===== DECODE STAGE TESTBENCH =====");

        // ------------------------------------
        // TEST 1: Reset
        // ------------------------------------
        $display("\nTEST 1: Reset");

        @(posedge clk);
        #1;

        check(RD1E, 0, "Reset RD1E");
        check(RD2E, 0, "Reset RD2E");
        check(RegWriteE, 0, "Reset RegWriteE");
        check(MACE, 0, "Reset MACE");
        check(RsE, 0, "Reset RsE");
        check({MemtoRegE, MemWriteE, ALUControlE, ALUSrcE, RegDstE}, 0, "Reset remaining controls");


        reset = 0;

        // ------------------------------------
        // Initialize registers through WB
        // ------------------------------------
        $display("\nInitializing register file");

        // Write $t0 = 10 (register 8)
        WE3 = 1;
        WriteRegW = 5'd8;
        ResultW = 32'd10;

        @(negedge clk);
        #1;

        // Write $t1 = 3 (register 9)
        WriteRegW = 5'd9;
        ResultW = 32'd3;

        @(negedge clk);
        #1;

        WE3 = 0;

        // ------------------------------------
        // TEST 2: R-type ADD
        // add $t2, $t0, $t1
        // ------------------------------------
        $display("\nTEST 2: R-type ADD");

        apply_instruction(
            {6'b000000, 5'd8, 5'd9, 5'd10,
             5'd0, 6'b100000},
            32'h00001004
        );

        check(RD1E, 32'd10, "ADD RD1E");
        check(RD2E, 32'd3, "ADD RD2E");
        check(RtE, 5'd9, "ADD RtE");
        check(RdE, 5'd10, "ADD RdE");
        check(RegWriteE, 1, "ADD RegWriteE");
        check(RegDstE, 1, "ADD RegDstE");
        check(ALUSrcE, 0, "ADD ALUSrcE");
        check(ALUControlE, 4'b0010, "ADD ALUControlE");
        check(RsD, 5'd8, "ADD RsD");
        check(RtD, 5'd9, "ADD RtD");
        check(RsE, 5'd8, "ADD RsE");
        check(MACE, 0, "ADD MACE");

        // ------------------------------------
        // TEST 3: ADDI with negative immediate
        // addi $t2, $t0, -2
        // ------------------------------------
        $display("\nTEST 3: ADDI");

        apply_instruction(
            {6'b001000, 5'd8, 5'd10, 16'hFFFE},
            32'h00001008
        );

        check(SignImmE, 32'hFFFFFFFE, "ADDI Sign Extension");
        check(ALUControlE, 4'b0010, "ADDI ALUControlE");
        check(ALUSrcE, 1, "ADDI ALUSrcE");
        check(RegDstE, 0, "ADDI RegDstE");
        check(RegWriteE, 1, "ADDI RegWriteE");

        // ------------------------------------
        // TEST 4: ANDI with zero extension
        // andi $t2, $t0, 0x8001
        // ------------------------------------
        $display("\nTEST 4: ANDI");

        apply_instruction(
            {6'b001100, 5'd8, 5'd10, 16'h8001},
            32'h0000100C
        );

        check(SignImmE, 32'h00008001, "ANDI Zero Extension");
        check(ALUControlE, 4'b0000, "ANDI ALUControlE");
        check(ALUSrcE, 1, "ANDI ALUSrcE");
        check(RegWriteE, 1, "ANDI RegWriteE");

        // ------------------------------------
        // TEST 5: LW
        // lw $t2, 16($t0)
        // ------------------------------------
        $display("\nTEST 5: LW");

        apply_instruction(
            {6'b100011, 5'd8, 5'd10, 16'd16},
            32'h00001010
        );

        check(SignImmE, 32'd16, "LW Immediate");
        check(RegWriteE, 1, "LW RegWriteE");
        check(MemtoRegE, 1, "LW MemtoRegE");
        check(MemWriteE, 0, "LW MemWriteE");
        check(ALUSrcE, 1, "LW ALUSrcE");
        check(ALUControlE, 4'b0010, "LW ALUControlE");

        // ------------------------------------
        // TEST 6: BEQ
        // beq $t0, $t1, -4
        // ------------------------------------
        $display("\nTEST 6: BEQ");

        apply_instruction(
            {6'b000100, 5'd8, 5'd9, 16'hFFFC},
            32'h00001014
        );

        check(BranchD, 1, "BEQ BranchD");
        check(dut.EqualD, 0, "BEQ unequal registers");
        check(PCSrcD, 0, "BEQ not taken");
        check(PCBranchD, 32'h00001004, "BEQ negative target");
        check(RegWriteE, 0, "BEQ RegWriteE");
        check(ALUSrcE, 0, "BEQ ALUSrcE");
        check(ALUControlE, 4'b0110, "BEQ ALUControlE");
        check(SignImmE, 32'hFFFFFFFC, "BEQ Sign Extension");

        // ------------------------------------
        // TEST 7: SRA
        // sra $t2, $t1, 3
        // ------------------------------------
        $display("\nTEST 7: SRA");

        apply_instruction(
            {6'b000000, 5'd0, 5'd9, 5'd10,
             5'd3, 6'b000011},
            32'h00001018
        );

        check(ALUControlE, 4'b1010, "SRA ALUControlE");
        check(SignImmE[10:6], 5'd3, "SRA Shift Amount");
        check(RtE, 5'd9, "SRA RtE");
        check(RdE, 5'd10, "SRA RdE");

        // ------------------------------------
        // TEST 8: Jump
        // ------------------------------------
        $display("\nTEST 8: Jump");

        apply_instruction(
            {6'b000010, 26'h0001234},
            32'hA0001004
        );

        check(JumpD, 1, "JumpD");
        check(PCJumpD, 32'hA00048D0, "Jump Target");
        check(RegWriteE, 0, "Jump RegWriteE");
        check(MemWriteE, 0, "Jump MemWriteE");

        // ------------------------------------
        // TEST 9: Early branch forwarding (both comparator inputs)
        // ------------------------------------
        $display("\nTEST 9: BRANCH FORWARDING");
        // $t0 = 10, $t1 = 3. Forward 3 to the first comparator input.
        ForwardAD = 1;
        ALUOutM = 32'd3;
        apply_instruction({6'b000100, 5'd8, 5'd9, 16'd3}, 32'h1004);
        check(dut.EqIn1D, 3, "ForwardAD selects MEM");
        check(dut.EqIn2D, 3, "Operand B from RF");
        check(dut.EqualD, 1, "ForwardAD equal");
        check(PCSrcD, 1, "ForwardAD taken");
        check(PCBranchD, 32'h1010, "Positive branch target");
        check(RD1E, 10, "ID/EX RD1 remains raw RF");
        check(RD2E, 3, "ID/EX RD2 remains raw RF");

        // Forward 10 to the second comparator input.
        ForwardAD = 0;
        ForwardBD = 1;
        ALUOutM = 32'd10;
        #1;
        check(dut.EqIn1D, 10, "Operand A from RF");
        check(dut.EqIn2D, 10, "ForwardBD selects MEM");
        check(dut.EqualD, 1, "ForwardBD equal");
        check(PCSrcD, 1, "ForwardBD taken");
        ALUOutM = 32'd99;
        #1;
        check(PCSrcD, 0, "Forwarded operands unequal");

        ForwardAD = 1;
        #1;
        check(dut.EqualD, 1, "Both comparator operands forwarded");
        check(PCSrcD, 1, "Both forwarded taken");
        ForwardAD = 0;
        ForwardBD = 0;
        #1;
        check(PCSrcD, 0, "Forwarding disabled");

        apply_instruction({6'b000100, 5'd8, 5'd8, 16'd1}, 32'h2004);
        check(dut.EqualD, 1, "BEQ equal without forwarding");
        check(PCSrcD, 1, "BEQ taken without forwarding");
        apply_instruction({6'b000000, 5'd8, 5'd8, 5'd10, 5'd0, 6'b100000}, 32'h2008);
        check(dut.EqualD, 1, "Nonbranch equal operands");
        check(PCSrcD, 0, "Nonbranch never selects branch PC");

        // ------------------------------------
        // TEST 10: MAC decode, both acc modes
        // ------------------------------------
        $display("\nTEST 10: MAC DECODE");
        apply_instruction(32'h71098030, 32'h3004);
        check(MACE, 1, "MAC MACE");
        check(RegWriteE, 1, "MAC RegWriteE");
        check(RegDstE, 1, "MAC RegDstE");
        check(ALUSrcE, 0, "MAC ALUSrcE");
        check(MemWriteE, 0, "MAC MemWriteE");
        check(MemtoRegE, 0, "MAC MemtoRegE");
        check(RsE, 8, "MAC RsE");
        check(RtE, 9, "MAC RtE");
        check(RdE, 16, "MAC RdE");
        check(RD1E, 10, "MAC RD1E");
        check(RD2E, 3, "MAC RD2E");
        check(SignImmE[6], 0, "MAC acc=0");
        apply_instruction(32'h71098070, 32'h3008);
        check(MACE, 1, "MAC acc=1 MACE");
        check(SignImmE[6], 1, "MAC acc=1");

        // ------------------------------------
        // TEST 11: Flush priority and recovery
        // ------------------------------------
        $display("\nTEST 11: FLUSH E");
        @(negedge clk);
        #1;
        FlushE = 1;
        #1;
        check(MACE, 1, "FlushE is synchronous");
        @(posedge clk);
        #1;
        check({RegWriteE, MemtoRegE, MemWriteE, ALUControlE,
               ALUSrcE, RegDstE, MACE}, 0, "Flush all 10 control bits");
        check({RsE, RtE, RdE}, 0, "Flush all register indices");
        check(RD1E, 0, "Flush RD1E");
        check(RD2E, 0, "Flush RD2E");
        check(SignImmE, 0, "Flush SignImmE");
        // MAC stays in ID, just as IF/ID would hold it during a stall.
        @(negedge clk);
        #1;
        FlushE = 0;
        @(posedge clk);
        #1;
        check(MACE, 1, "MAC enters EX after stall");
        check(RegWriteE, 1, "RegWriteE recovers");
        apply_instruction({6'b001000, 5'd8, 5'd10, 16'd1}, 32'h300C);
        check(MACE, 0, "MACE clears on next non-MAC");

        // Verify asynchronous reset also clears a previously active MAC.
        apply_instruction(32'h71098070, 32'h3010);
        reset = 1;
        #1;
        check(MACE, 0, "Async reset clears MACE");
        check(RegWriteE, 0, "Async reset clears RegWriteE");
        reset = 0;

        // ------------------------------------
        // Final result
        // ------------------------------------
        if (errors == 0)
            $display("\nALL DECODE TESTS PASSED!");
        else
            $display("\nDECODE TESTS FAILED: %0d errors", errors);

        $stop;
    end

endmodule
