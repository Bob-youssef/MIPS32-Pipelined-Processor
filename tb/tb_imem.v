`timescale 1ns/1ps

module tb_imem;
    reg [31:0] a;
    wire [31:0] rd;

    integer errors;

    imem uut (.a(a), .rd(rd));

    initial begin
        $dumpfile("waves/vcd/imem_waves.vcd");
        $dumpvars(0, tb_imem);
        errors = 0;

        a = 32'h00000000; #10;
        if (rd !== 32'h20080005) begin $display("FAIL addr 0x00: %h", rd); errors = errors + 1; end

        a = 32'h00000004; #10;
        if (rd !== 32'h2009000a) begin $display("FAIL addr 0x04: %h", rd); errors = errors + 1; end

        a = 32'h00000010; #10;
        if (rd !== 32'h01095020) begin $display("FAIL addr 0x10: %h", rd); errors = errors + 1; end

        // word 64 (0x100) must be 0, not wrapped to word 0
        a = 32'h00000100; #10;
        if (rd !== 32'h00000000) begin $display("FAIL addr 0x100 wrap: %h", rd); errors = errors + 1; end

        a = 32'h000003FC; #10;
        if (rd !== 32'h00000000) begin $display("FAIL addr 0x3FC: %h", rd); errors = errors + 1; end

        if (errors == 0)
            $display("tb_imem PASSED");
        else
            $display("tb_imem FAILED (%0d errors)", errors);

        $finish;
    end
endmodule
