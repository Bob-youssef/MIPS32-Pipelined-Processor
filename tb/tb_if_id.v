`timescale 1ns/1ps

module tb_if_id;
    reg clk;
    reg reset;
    reg StallD, FlushD;
    reg [31:0] InstrF, PCPlus4F;
    wire [31:0] InstrD, PCPlus4D;

    integer errors;

    if_id uut (
        .clk(clk),
        .reset(reset),
        .StallD(StallD),
        .FlushD(FlushD),
        .InstrF(InstrF),
        .PCPlus4F(PCPlus4F),
        .InstrD(InstrD),
        .PCPlus4D(PCPlus4D)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waves/vcd/if_id_waves.vcd");
        $dumpvars(0, tb_if_id);
        errors = 0;

        // reset
        reset = 1; StallD = 0; FlushD = 0;
        InstrF = 32'h11111111; PCPlus4F = 32'h00000004;
        @(posedge clk); #1;
        if (InstrD !== 32'h0 || PCPlus4D !== 32'h0) begin
            $display("FAIL reset"); errors = errors + 1;
        end

        // normal latch
        @(negedge clk); reset = 0; InstrF = 32'h01010101; PCPlus4F = 32'h00000004;
        @(posedge clk); #1;
        if (InstrD !== 32'h01010101 || PCPlus4D !== 32'h00000004) begin
            $display("FAIL normal latch"); errors = errors + 1;
        end

        // stall hold
        @(negedge clk); StallD = 1; FlushD = 0; InstrF = 32'hAAAAAAAA; PCPlus4F = 32'h00000008;
        @(posedge clk); #1;
        if (InstrD !== 32'h01010101 || PCPlus4D !== 32'h00000004) begin
            $display("FAIL stall hold"); errors = errors + 1;
        end

        // stall + flush together: must hold, not flush
        @(negedge clk); StallD = 1; FlushD = 1; InstrF = 32'hBBBBBBBB; PCPlus4F = 32'h0000000C;
        @(posedge clk); #1;
        if (InstrD !== 32'h01010101 || PCPlus4D !== 32'h00000004) begin
            $display("FAIL stall+flush priority"); errors = errors + 1;
        end

        // flush when not stalled
        @(negedge clk); StallD = 0; FlushD = 1; InstrF = 32'hCCCCCCCC; PCPlus4F = 32'h00000010;
        @(posedge clk); #1;
        if (InstrD !== 32'h0 || PCPlus4D !== 32'h0) begin
            $display("FAIL flush clear"); errors = errors + 1;
        end

        // resume normal latch
        @(negedge clk); StallD = 0; FlushD = 0; InstrF = 32'h89ABCDEF; PCPlus4F = 32'h00000014;
        @(posedge clk); #1;
        if (InstrD !== 32'h89ABCDEF || PCPlus4D !== 32'h00000014) begin
            $display("FAIL resume latch"); errors = errors + 1;
        end

        if (errors == 0)
            $display("tb_if_id PASSED");
        else
            $display("tb_if_id FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
