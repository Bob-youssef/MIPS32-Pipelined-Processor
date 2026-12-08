// Hazard unit: EX/ID forwarding, load-use stall, and branch stall

module hazard_unit (
    input  [4:0] RsD, RtD, RsE, RtE, WriteRegE, WriteRegM, WriteRegW,
    input        RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM, BranchD,
    output reg [1:0] ForwardAE, ForwardBE,
    output       ForwardAD, ForwardBD, StallF, StallD, FlushE
);

    wire lwstall, branchstall;

    // EX forwarding (MEM before WB, ignore $zero)
    always @(*) begin
        if ((RsE != 5'd0) && (RsE == WriteRegM) && RegWriteM)
            ForwardAE = 2'b10;
        else if ((RsE != 5'd0) && (RsE == WriteRegW) && RegWriteW)
            ForwardAE = 2'b01;
        else
            ForwardAE = 2'b00;

        if ((RtE != 5'd0) && (RtE == WriteRegM) && RegWriteM)
            ForwardBE = 2'b10;
        else if ((RtE != 5'd0) && (RtE == WriteRegW) && RegWriteW)
            ForwardBE = 2'b01;
        else
            ForwardBE = 2'b00;
    end

    // ID branch forwarding
    assign ForwardAD = (RsD != 5'd0) && (RsD == WriteRegM) && RegWriteM;
    assign ForwardBD = (RtD != 5'd0) && (RtD == WriteRegM) && RegWriteM;

    // load-use and branch stalls
    assign lwstall = ((RsD == RtE) || (RtD == RtE)) && MemtoRegE && (RtE != 5'd0);
    assign branchstall = (BranchD && RegWriteE && (WriteRegE != 5'd0) && ((WriteRegE == RsD) || (WriteRegE == RtD))) ||
                         (BranchD && MemtoRegM && (WriteRegM != 5'd0) && ((WriteRegM == RsD) || (WriteRegM == RtD)));

    assign StallF = lwstall || branchstall;
    assign StallD = lwstall || branchstall;
    assign FlushE = lwstall || branchstall;

endmodule
