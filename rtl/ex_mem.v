// EX/MEM pipeline register (passes EX control and data to MEM)

module ex_mem (
    input clk, reset, RegWriteE, MemtoRegE, MemWriteE,
    input [31:0] ALUOutE, WriteDataE,
    input [4:0] WriteRegE,
    output reg RegWriteM, MemtoRegM, MemWriteM,
    output reg [31:0] ALUOutM, WriteDataM,
    output reg [4:0] WriteRegM
);

always @(posedge clk or posedge reset) begin
    if (reset) begin
        RegWriteM  <= 1'b0;
        MemtoRegM  <= 1'b0;
        MemWriteM  <= 1'b0;
        ALUOutM    <= 32'h00000000;
        WriteDataM <= 32'h00000000;
        WriteRegM  <= 5'b00000;
    end else begin
        RegWriteM  <= RegWriteE;
        MemtoRegM  <= MemtoRegE;
        MemWriteM  <= MemWriteE;
        ALUOutM    <= ALUOutE;
        WriteDataM <= WriteDataE;
        WriteRegM  <= WriteRegE;
    end
end

endmodule
