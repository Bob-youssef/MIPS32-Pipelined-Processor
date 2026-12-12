`timescale 1ns/1ps

// top level testbench: loads a program into imem, runs the pipeline until the last
// instruction reaches WB, prints PC / instruction / hazard signals every cycle,
// counts cycles, stall bubbles and flush bubbles, prints the CPI, then checks
// the registers and dmem.
//
// programs (xsim ... -testplusarg <name>):
//   default     test1.hex      (Milestone 1, with nops)
//   test2       test2.hex      (Milestone 1, with nops)
//   m2_hazards  m2_hazards.hex (Milestone 2 hazard test, no nops)
//   m2_conv     m2_conv.hex + conv_dmem.hex in dmem (convolution, no nops)
// run from the repo root so the test/ paths work
// (in a Vivado project add the .hex files to the simulation sources)

// change these if the names inside mips.v are different
`define IMEM   dut.imem1.RAM
`define DMEM   dut.dmem1.RAM
`define RF     dut.decode_0.register_file_0.registers
`define PC     dut.PCF
`define INSTRD dut.InstrD
`define STALLF dut.StallF
`define STALLD dut.StallD
`define FLUSHD dut.FlushD
`define FLUSHE dut.FlushE
`define FWDAE  dut.ForwardAE
`define FWDBE  dut.ForwardBE
`define FWDAD  dut.ForwardAD
`define FWDBD  dut.ForwardBD
`define ACC    dut.execute_0.mac_unit_0.ACC

module tb_mips;
    reg clk, reset;

    mips dut (.clk(clk), .reset(reset));

    // Memory probes so dmem[0] and convolution outputs y[0..4] = dmem[16..20] appear in VCD/waveforms
    wire [31:0] dmem_0  = `DMEM[0];
    wire [31:0] dmem_16 = `DMEM[16];
    wire [31:0] dmem_17 = `DMEM[17];
    wire [31:0] dmem_18 = `DMEM[18];
    wire [31:0] dmem_19 = `DMEM[19];
    wire [31:0] dmem_20 = `DMEM[20];

    integer test, errors, i;
    integer cycle, endcycle, stalls, flushes, lastpc;
    integer exp_ic, exp_cycles, exp_stalls, exp_flushes;
    reg [8*64-1:0] hexfile;

    always #5 clk = ~clk;

    task check;
        input [8*8-1:0] name;
        input [31:0] got, expected;
        begin
            if (got !== expected) begin
                $display("FAIL: %0s = %h, expected %h", name, got, expected);
                errors = errors + 1;
            end else
                $display("PASS: %0s = %h", name, got);
        end
    endtask

    task check_int;
        input [8*8-1:0] name;
        input integer got, expected;
        begin
            if (got != expected) begin
                $display("FAIL: %0s = %0d, expected %0d", name, got, expected);
                errors = errors + 1;
            end else
                $display("PASS: %0s = %0d", name, got);
        end
    endtask

    initial begin
        errors = 0;
        if ($test$plusargs("m2_conv")) begin
            test = 4; hexfile = "test/m2_conv.hex";
            exp_ic = 72; exp_cycles = 91; exp_stalls = 10; exp_flushes = 5;
            $dumpfile("waves/vcd/m2_conv.vcd");
        end else if ($test$plusargs("m2_hazards")) begin
            test = 3; hexfile = "test/m2_hazards.hex";
            exp_ic = 21; exp_cycles = 35; exp_stalls = 5; exp_flushes = 5;
            $dumpfile("waves/vcd/m2_hazards.vcd");
        end else if ($test$plusargs("test2")) begin
            test = 2; hexfile = "test/test2.hex";
            exp_ic = 19; exp_cycles = 25; exp_stalls = 0; exp_flushes = 2;
            $dumpfile("waves/vcd/mips_test2.vcd");
        end else begin
            test = 1; hexfile = "test/test1.hex";
            exp_ic = 12; exp_cycles = 16; exp_stalls = 0; exp_flushes = 0;
            $dumpfile("waves/vcd/mips_test1.vcd");
        end

        $dumpvars(0, tb_mips);

        clk = 0;
        reset = 1;
        #1;
        for (i = 0; i < 256; i = i + 1) `IMEM[i] = 32'h00000000;
        $readmemh(hexfile, `IMEM);
        if (test == 4) $readmemh("test/conv_dmem.hex", `DMEM);

        // the last instruction is the last non-zero word of the program
        lastpc = 0;
        for (i = 0; i < 256; i = i + 1)
            if (`IMEM[i] !== 32'h00000000) lastpc = 4 * i;
        $display("running %0s, last instruction at %h", hexfile, lastpc);

        // cycle 1 is the cycle where the first instruction is in IF
        @(negedge clk) reset = 0;
        cycle = 0; endcycle = 0; stalls = 0; flushes = 0;

        // when PC = last + 4 the last instruction is in ID, it reaches WB 3 cycles later
        while ((endcycle == 0 || cycle < endcycle) && cycle < 300) begin
            #1;
            cycle = cycle + 1;
            if (`STALLF) stalls = stalls + 1;
            if (`FLUSHD && !`STALLD) flushes = flushes + 1;
            if (endcycle == 0 && `PC == lastpc + 4 && !`STALLF) endcycle = cycle + 3;
            $display("cycle %2d: PCF=%h InstrD=%h StallF=%b FlushD=%b FlushE=%b FwdAE=%b FwdBE=%b FwdAD=%b FwdBD=%b ACC=%0d",
                     cycle, `PC, `INSTRD, `STALLF, `FLUSHD, `FLUSHE, `FWDAE, `FWDBE, `FWDAD, `FWDBD, $signed(`ACC));
            @(negedge clk);
        end
        #1;

        $display("---- cycles / CPI ----");
        $display("instructions executed = %0d (from the program)", exp_ic);
        $display("total cycles = %0d, stall bubbles = %0d, flush bubbles = %0d", cycle, stalls, flushes);
        $display("CPI = %0d / %0d = %f", cycle, exp_ic, cycle * 1.0 / exp_ic);
        check_int("cycles", cycle, exp_cycles);
        check_int("stalls", stalls, exp_stalls);
        check_int("flushes", flushes, exp_flushes);
        check_int("IC+4+bub", exp_ic + 4 + stalls + flushes, cycle);

        $display("---- registers ----");
        if (test == 4) begin
            check("$s0", `RF[16], 20);
            check("$s1", `RF[17], 20);
            check("$s2", `RF[18], 29);
            check("$s3", `RF[19], 84);
            check("$s4", `RF[20], 2);
            check("$s5", `RF[21], 1);
            check("$s6", `RF[22], 3);
            check("$s7", `RF[23], 32'hFFFFFFFF);
            check("$t0", `RF[8],  5);
            check("$t1", `RF[9],  6);
            check("$t2", `RF[10], 7);
            check("$t3", `RF[11], 8);
            check("$t7", `RF[15], 29);
            check("$zero", `RF[0], 0);
            check("ACC", `ACC, 29);
            $display("---- data memory ----");
            check("y[0]", `DMEM[16], 9);
            check("y[1]", `DMEM[17], 14);
            check("y[2]", `DMEM[18], 19);
            check("y[3]", `DMEM[19], 24);
            check("y[4]", `DMEM[20], 29);
        end else if (test == 3) begin
            check("$t0", `RF[8],  5);
            check("$t1", `RF[9],  15);
            check("$t2", `RF[10], 20);
            check("$t3", `RF[11], 10);
            check("$t4", `RF[12], 20);
            check("$t5", `RF[13], 25);
            check("$t6", `RF[14], 25);
            check("$s0", `RF[16], 5);
            check("$s1", `RF[17], 7);
            check("$s2", `RF[18], 20);
            check("$s3", `RF[19], 20);
            check("$s4", `RF[20], 1);
            check("$s5", `RF[21], 110);
            check("$s6", `RF[22], 115);
            check("$s7", `RF[23], 0);
            check("ACC", `ACC, 110);
            $display("---- data memory ----");
            check("mem[0]", `DMEM[0], 20);
        end else if (test == 2) begin
            check("$t0", `RF[8],  32'h000080FF);
            check("$t1", `RF[9],  32'hFFFFFFF0);
            check("$t2", `RF[10], 32'h000080F0);
            check("$t3", `RF[11], 32'h00000055);
            check("$t4", `RF[12], 32'h00000000);
            check("$t5", `RF[13], 32'h00000055);
            check("$t6", `RF[14], 32'h00000000);
            check("$t7", `RF[15], 32'h00008100);
            $display("---- data memory ----");
            check("mem[4]", `DMEM[1], 32'h00000055);
            check("mem[8]", `DMEM[2], 32'h00008100);
        end else begin
            check("$t0", `RF[8],  5);
            check("$t1", `RF[9],  10);
            check("$t2", `RF[10], 15);
            check("$t3", `RF[11], 5);
            check("$t4", `RF[12], 0);
            check("$t5", `RF[13], 15);
            check("$t6", `RF[14], 15);
            check("$t7", `RF[15], 40);
            check("$s0", `RF[16], 5);
            check("$s1", `RF[17], 5);
        end

        if (errors == 0) $display("%0s PASSED", hexfile);
        else $display("%0s FAILED (%0d errors)", hexfile, errors);
        $finish;
    end
endmodule
