module branch_unit (
    input logic [31:0] pc,
    input logic [31:0] rs1_data,
    input logic [31:0] rs2_data,
    input logic [31:0] imm_out,
    input logic [2:0] funct3,
    input logic branch,
    input logic jump,
    input logic is_jalr,
    output logic [31:0] next_pc,
    output logic [31:0] pc_plus_4
);
    
    always_comb begin
        
    end

endmodule
