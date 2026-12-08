// Program Counter register (updates on posedge clk, holds on StallF)

module pc_reg (
    input clk, reset, StallF,
    input [31:0] PCNext,
    output reg [31:0] PCF
);

always @(posedge clk or posedge reset) begin
    if (reset)        PCF <= 32'h00000000;
    else if (!StallF) PCF <= PCNext;
end

endmodule
