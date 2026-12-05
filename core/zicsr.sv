module zicsr (
    input logic clk,
    input logic rst,
    input logic csr_en,
    input logic [31:20] csr,
    input logic [19:15] rs1,
    input logic [14:12] funct3,
    input logic [11:7] rd,
    input logic [6:0] opcode,
    output logic [31:0] csr_rdata
);
    
always_comb begin
    
end

always_ff @(posedge clk) begin
    
end

endmodule
