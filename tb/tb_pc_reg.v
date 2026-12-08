`timescale 1ns/1ps

module tb_pc_reg;
    reg clk;
    reg reset;
    reg StallF;
    reg [31:0] PCNext;
    wire [31:0] PCF;

    integer errors;

    pc_reg uut (
        .clk(clk),
        .reset(reset),
        .StallF(StallF),
        .PCNext(PCNext),
        .PCF(PCF)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waves/vcd/pc_reg_waves.vcd");
        $dumpvars(0, tb_pc_reg);
        errors = 0;

        // reset
        reset = 1; StallF = 0; PCNext = 32'h00000004;
        @(posedge clk); #1;
        if (PCF !== 32'h00000000) begin $display("FAIL reset: PCF=%h", PCF); errors = errors + 1; end

        // normal advance
        @(negedge clk); reset = 0; PCNext = 32'h00000004;
        @(posedge clk); #1;
        if (PCF !== 32'h00000004) begin $display("FAIL step1: PCF=%h", PCF); errors = errors + 1; end

        @(negedge clk); PCNext = 32'h00000008;
        @(posedge clk); #1;
        if (PCF !== 32'h00000008) begin $display("FAIL step2: PCF=%h", PCF); errors = errors + 1; end

        // stall hold for 2 cycles
        @(negedge clk); StallF = 1; PCNext = 32'h0000000C;
        @(posedge clk); #1;
        if (PCF !== 32'h00000008) begin $display("FAIL stall1: PCF=%h", PCF); errors = errors + 1; end

        @(negedge clk); PCNext = 32'h00000010;
        @(posedge clk); #1;
        if (PCF !== 32'h00000008) begin $display("FAIL stall2: PCF=%h", PCF); errors = errors + 1; end

        // resume after stall
        @(negedge clk); StallF = 0; PCNext = 32'h00000014;
        @(posedge clk); #1;
        if (PCF !== 32'h00000014) begin $display("FAIL resume: PCF=%h", PCF); errors = errors + 1; end

        // reset while stalled
        @(negedge clk); StallF = 1; reset = 1;
        @(posedge clk); #1;
        if (PCF !== 32'h00000000) begin $display("FAIL reset+stall: PCF=%h", PCF); errors = errors + 1; end

        if (errors == 0)
            $display("tb_pc_reg PASSED");
        else
            $display("tb_pc_reg FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
