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
    
    logic branch_taken;
    assign pc_plus_4 = pc + 32'd4;

    always_comb begin
        case (funct3)
            3'b000: branch_taken = (rs1_data == rs2_data);
            3'b001: branch_taken = (rs1_data != rs2_data);
            3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data));
            3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data));
            3'b110: branch_taken = (rs1_data < rs2_data);
            3'b111: branch_taken = (rs1_data >= rs2_data);
            default: branch_taken = 1'b0;
        endcase

        if (jump && is_jalr) begin
            next_pc = (rs1_data + imm_out) & ~32'd1;
        end else if (jump || (branch && branch_taken)) begin
            next_pc = pc + imm_out;
        end else begin
            next_pc = pc_plus_4;
        end

    end

endmodule
