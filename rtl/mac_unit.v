// MAC unit for the mac instruction (sits in parallel with the ALU in EX)
// MACResult = (AccE ? ACC : 0) + SrcAE * SrcBE  (signed, low 32 bits kept)
// ACC is cleared by reset and loads MACResult on the rising edge only when MACE = 1
// inputs: clk, reset, MACE, AccE (= SignImmE[6]), SrcAE, SrcBE
// output: MACResult

module mac_unit (
    input clk, reset,
    input MACE, AccE,
    input [31:0] SrcAE, SrcBE,
    output [31:0] MACResult
);

reg [31:0] ACC;
wire [31:0] prod;

assign prod = $signed(SrcAE) * $signed(SrcBE);
assign MACResult = (AccE ? ACC : 32'h00000000) + prod;

always @(posedge clk or posedge reset) begin
    if (reset)
        ACC <= 32'h00000000;
    else if (MACE)
        ACC <= MACResult;
end

endmodule
