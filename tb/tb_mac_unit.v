`timescale 1ns/1ps

// testbench for mac_unit: first tap (acc=0), accumulate (acc=1), negative operand,
// restart after a long sum, MACE=0 keeps ACC, and reset clears ACC.
// the inputs change on the falling edge, ACC loads on the rising edge.

module tb_mac_unit;
    reg clk, reset, MACE, AccE;
    reg [31:0] SrcAE, SrcBE;
    wire [31:0] MACResult;

    mac_unit uut (
        .clk(clk), .reset(reset), .MACE(MACE), .AccE(AccE),
        .SrcAE(SrcAE), .SrcBE(SrcBE), .MACResult(MACResult)
    );

    integer errors = 0;

    always #5 clk = ~clk;

    // set the inputs, check MACResult, then let one rising edge pass
    task mac;
        input [8*24-1:0] name;
        input en, acc;
        input [31:0] a, b, expected;
        begin
            MACE = en; AccE = acc; SrcAE = a; SrcBE = b;
            #1;
            if (MACResult !== expected) begin
                $display("FAIL: %0s -> MACResult=%h (%0d), expected %h (%0d)",
                         name, MACResult, $signed(MACResult), expected, $signed(expected));
                errors = errors + 1;
            end else
                $display("PASS: %0s -> MACResult=%0d", name, $signed(MACResult));
            @(negedge clk);
        end
    endtask

    task check_acc;
        input [8*24-1:0] name;
        input [31:0] expected;
        begin
            if (uut.ACC !== expected) begin
                $display("FAIL: %0s -> ACC=%h, expected %h", name, uut.ACC, expected);
                errors = errors + 1;
            end else
                $display("PASS: %0s -> ACC=%0d", name, $signed(uut.ACC));
        end
    endtask

    initial begin
        $dumpfile("waves/vcd/mac_unit.vcd");
        $dumpvars(0, tb_mac_unit);

        clk = 0; reset = 1; MACE = 0; AccE = 0; SrcAE = 0; SrcBE = 0;
        #12 reset = 0;
        @(negedge clk);
        check_acc("after reset", 0);

        // 1) first tap, acc = 0: ACC = 1*2
        mac("first tap 1*2", 1, 0, 1, 2, 2);
        check_acc("ACC after first tap", 2);

        // 2) accumulate: y[0] = 1*2 + 2*1 + 3*3 + 4*(-1) = 9
        mac("acc 2*1", 1, 1, 2, 1, 4);
        mac("acc 3*3", 1, 1, 3, 3, 13);
        // 3) negative operand
        mac("acc 4*(-1)", 1, 1, 4, 32'hFFFFFFFF, 9);
        check_acc("y[0]", 9);

        // two negatives give a positive product
        mac("acc (-3)*(-5)", 1, 1, 32'hFFFFFFFD, 32'hFFFFFFFB, 24);

        // a long sum, then 4) restart with acc = 0 drops the old sum
        mac("acc 100*100", 1, 1, 100, 100, 10024);
        mac("acc 1000*7", 1, 1, 1000, 7, 17024);
        mac("restart 6*7", 1, 0, 6, 7, 42);
        check_acc("ACC after restart", 42);

        // 5) MACE = 0: the result is still computed but ACC must not change
        mac("MACE=0, acc 10*10", 0, 1, 10, 10, 142);
        mac("MACE=0, new 5*5", 0, 0, 5, 5, 25);
        check_acc("ACC kept with MACE=0", 42);

        // overflow wraps around (only the low 32 bits are kept)
        mac("restart 0x10000^2", 1, 0, 32'h00010000, 32'h00010000, 0);
        mac("acc 0x7FFFFFFF*2", 1, 1, 32'h7FFFFFFF, 2, 32'hFFFFFFFE);

        // 6) reset clears ACC
        mac("acc 1*1", 1, 1, 1, 1, 32'hFFFFFFFF);
        reset = 1; #2; reset = 0;
        check_acc("ACC after reset", 0);
        mac("acc after reset 3*4", 1, 1, 3, 4, 12);
        check_acc("ACC", 12);

        if (errors == 0) $display("tb_mac_unit: ALL TESTS PASSED");
        else $display("tb_mac_unit: %0d TESTS FAILED", errors);
        $finish;
    end
endmodule
