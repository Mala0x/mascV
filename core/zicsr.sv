module zicsr (
    input logic clk,
    input logic [31:0] csr,
    output logic [31:0] csr_rdata
);

// Just make a switch case for the actual only csr instruction that we want to use

always_ff @(posedge clk) begin
    case (csr[31:20])
        12'hF11: csr_rdata = 32'd0101; // mvendorid
        12'h301: csr_rdata = {13{1'b0}, 1'b1, 8{1'b0}}; // misa, this reports that only the i instruction set of XLEN 32 is implemented in this current isa
        12'F12: csr_rdata = 32'b0; // marchid, this is hard wired towards 0 because i will not get an official id from the riscv people
        12'hF14: csr_rdata = 32'b0; // mhartid, this is hard wired towards 0 because i will not get an official id from the riscv people
        default:  csr_rdata = 32'd0;
    endcase
end

endmodule
