`timescale 1ns/1ps

// testbench for mux3: checks all 4 select values (11 falls back to d0)

module tb_mux3;
    reg [31:0] d0, d1, d2;
    reg [1:0] s;
    wire [31:0] y;

    mux3 uut (.d0(d0), .d1(d1), .d2(d2), .s(s), .y(y));

    integer errors = 0;

    task check;
        input [31:0] expected;
        begin
            #10;
            if (y !== expected) begin
                $display("FAIL: s=%b y=%h, expected %h", s, y, expected);
                errors = errors + 1;
            end else
                $display("PASS: s=%b y=%h", s, y);
        end
    endtask

    initial begin
        $dumpfile("waves/vcd/mux3.vcd");
        $dumpvars(0, tb_mux3);

        d0 = 32'h11111111; d1 = 32'h22222222; d2 = 32'h33333333;
        s = 2'b00; check(32'h11111111);
        s = 2'b01; check(32'h22222222);
        s = 2'b10; check(32'h33333333);
        s = 2'b11; check(32'h11111111);

        // change the data with s fixed, the output has to follow
        s = 2'b10; d2 = 32'hDEADBEEF; check(32'hDEADBEEF);
        s = 2'b01; d1 = 32'h00000000; check(32'h00000000);

        if (errors == 0) $display("tb_mux3: ALL TESTS PASSED");
        else $display("tb_mux3: %0d TESTS FAILED", errors);
        $finish;
    end
endmodule
