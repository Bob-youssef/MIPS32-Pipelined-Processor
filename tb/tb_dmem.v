`timescale 1ns/1ps

module tb_dmem;
    reg clk;
    reg we;
    reg [31:0] a;
    reg [31:0] wd;
    wire [31:0] rd;
    wire [31:0] rd_init;

    integer errors;

    dmem uut (
        .clk(clk), .we(we), .a(a), .wd(wd), .rd(rd)
    );

    // second instance to verify MEMFILE preload
    dmem #(.MEMFILE("test/test1.hex")) uut_init (
        .clk(clk), .we(1'b0), .a(a), .wd(32'h0), .rd(rd_init)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waves/vcd/dmem_waves.vcd");
        $dumpvars(0, tb_dmem);
        errors = 0;

        // check zero init and preload
        we = 0; a = 32'h00000000; wd = 32'h0;
        #2;
        if (rd !== 32'h00000000) begin $display("FAIL zero init: rd=%h", rd); errors = errors + 1; end
        if (rd_init !== 32'h20080005) begin $display("FAIL preload word0: %h", rd_init); errors = errors + 1; end

        a = 32'h00000004;
        #2;
        if (rd_init !== 32'h2009000a) begin $display("FAIL preload word1: %h", rd_init); errors = errors + 1; end

        // write word 1 (addr 0x04)
        @(negedge clk); a = 32'h00000004; wd = 32'h000000AA; we = 1;
        @(posedge clk); #1;
        if (rd !== 32'h000000AA) begin $display("FAIL write1: rd=%h", rd); errors = errors + 1; end

        // write word 2 (addr 0x08)
        @(negedge clk); a = 32'h00000008; wd = 32'h12345678; we = 1;
        @(posedge clk); #1;
        if (rd !== 32'h12345678) begin $display("FAIL write2: rd=%h", rd); errors = errors + 1; end

        // write when we = 0 should not overwrite
        @(negedge clk); a = 32'h00000004; wd = 32'hFFFFFFFF; we = 0;
        @(posedge clk); #1;
        if (rd !== 32'h000000AA) begin $display("FAIL we=0 protect: rd=%h", rd); errors = errors + 1; end

        if (errors == 0)
            $display("tb_dmem PASSED");
        else
            $display("tb_dmem FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
