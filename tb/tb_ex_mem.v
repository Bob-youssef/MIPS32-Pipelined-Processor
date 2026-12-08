`timescale 1ns/1ps

module tb_ex_mem;
    reg clk, reset, RegWriteE, MemtoRegE, MemWriteE;
    reg [31:0] ALUOutE, WriteDataE;
    reg [4:0] WriteRegE;

    wire RegWriteM, MemtoRegM, MemWriteM;
    wire [31:0] ALUOutM, WriteDataM;
    wire [4:0] WriteRegM;

    integer errors;

    ex_mem uut (
        .clk(clk), .reset(reset),
        .RegWriteE(RegWriteE), .MemtoRegE(MemtoRegE), .MemWriteE(MemWriteE),
        .ALUOutE(ALUOutE), .WriteDataE(WriteDataE), .WriteRegE(WriteRegE),
        .RegWriteM(RegWriteM), .MemtoRegM(MemtoRegM), .MemWriteM(MemWriteM),
        .ALUOutM(ALUOutM), .WriteDataM(WriteDataM), .WriteRegM(WriteRegM)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waves/vcd/ex_mem_waves.vcd");
        $dumpvars(0, tb_ex_mem);
        errors = 0;

        // reset
        reset = 1;
        RegWriteE = 1; MemtoRegE = 1; MemWriteE = 1;
        ALUOutE = 32'h12345678; WriteDataE = 32'hAABBCCDD; WriteRegE = 5'd10;
        @(posedge clk); #1;
        if (RegWriteM !== 0 || MemtoRegM !== 0 || MemWriteM !== 0 ||
            ALUOutM !== 32'h0 || WriteDataM !== 32'h0 || WriteRegM !== 5'd0) begin
            $display("FAIL reset"); errors = errors + 1;
        end

        // latch 1
        @(negedge clk);
        reset = 0;
        RegWriteE = 1; MemtoRegE = 1; MemWriteE = 0;
        ALUOutE = 32'h12345678; WriteDataE = 32'hAABBCCDD; WriteRegE = 5'd10;
        @(posedge clk); #1;
        if (RegWriteM !== 1 || MemtoRegM !== 1 || MemWriteM !== 0 ||
            ALUOutM !== 32'h12345678 || WriteDataM !== 32'hAABBCCDD || WriteRegM !== 5'd10) begin
            $display("FAIL latch1"); errors = errors + 1;
        end

        // latch 2
        @(negedge clk);
        RegWriteE = 0; MemtoRegE = 0; MemWriteE = 1;
        ALUOutE = 32'h87654321; WriteDataE = 32'h11223344; WriteRegE = 5'd21;
        @(posedge clk); #1;
        if (RegWriteM !== 0 || MemtoRegM !== 0 || MemWriteM !== 1 ||
            ALUOutM !== 32'h87654321 || WriteDataM !== 32'h11223344 || WriteRegM !== 5'd21) begin
            $display("FAIL latch2"); errors = errors + 1;
        end

        // reset again
        @(negedge clk); reset = 1;
        @(posedge clk); #1;
        if (RegWriteM !== 0 || MemtoRegM !== 0 || MemWriteM !== 0 ||
            ALUOutM !== 32'h0 || WriteDataM !== 32'h0 || WriteRegM !== 5'd0) begin
            $display("FAIL reset2"); errors = errors + 1;
        end

        if (errors == 0)
            $display("tb_ex_mem PASSED");
        else
            $display("tb_ex_mem FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
