// 3:1 mux, parameterized width, used for the EX forwarding (ForwardAE / ForwardBE)
// inputs: d0 (register value), d1 (ResultW), d2 (ALUOutM), s
// output: y (d0 when s = 11)

module mux3 #(parameter WIDTH = 32) (
    input [WIDTH-1:0] d0, d1, d2,
    input [1:0] s,
    output reg [WIDTH-1:0] y
);

always @(*) begin
    case (s)
        2'b00: y = d0;
        2'b01: y = d1;
        2'b10: y = d2;
        default: y = d0;
    endcase
end

endmodule
