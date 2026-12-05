module control_unit (
    input logic [6:0] opcode,
    output logic reg_write, // 0: no, 1: yes
    output logic alu_src_a, // 0: rs1_data, 1: PC
    output logic [1:0] alu_src_b, // 00: rs2_data, 01: imm_out, 10: 32'd4
    output logic [1:0] alu_op_mode, // 00: force ADD, 01: SUB/COMPARE, 10: decode funct3/funct7
    output logic mem_read, // 0: no, 1: yes
    output logic mem_write, // 0: no, 1:yes
    output logic [1:0] wb_src, // 00: ALU result, 01: Data Memory read data, 10: PC+4, 11: imm_out
    output logic branch, // 0: no, 1: yes
    output logic jump // 0: no, 1: yes
);

localparam logic [6:0] LUI_OP = 7'b0110111;
localparam logic [6:0] AUIPC_OP = 7'b0010111;
localparam logic [6:0] JAL_OP = 7'b1101111;
localparam logic [6:0] JALR_OP = 7'b1100111;
localparam logic [6:0] BRANCH_OP = 7'b1100011;
localparam logic [6:0] LOAD_OP = 7'b0000011;
localparam logic [6:0] STORE_OP = 7'b0100011;
localparam logic [6:0] IMM_OP = 7'b0010011;
localparam logic [6:0] REG_OP = 7'b0110011;

always_comb begin

        // default init everything to prevent reading garbage
        reg_write = 1'b0;
        alu_src_a = 1'b0;
        alu_src_b = 2'b00;
        alu_op_mode = 2'b00;
        mem_read = 1'b0;
        mem_write = 1'b0;
        wb_src = 2'b00;
        branch = 1'b0;
        jump = 1'b0;

    case (opcode)
        LUI_OP: begin
            reg_write = 1'b1;
            alu_src_b = 2'b01;
            wb_src = 2'b11;
        end
        AUIPC_OP: begin
            alu_src_a = 1'b1;
            alu_src_b = 2'b01;
            reg_write = 1'b1;
        end
        JAL_OP: begin
            alu_src_a = 1'b1;
            alu_src_b = 2'b01;
            wb_src = 2'b10;
            reg_write = 1'b1;
            jump = 1'b1;
        end
        JALR_OP: begin
            wb_src = 2'b10;
            alu_src_b = 2'b01;
            reg_write = 1'b1;
            jump = 1'b1;
        end
        BRANCH_OP: begin
            alu_op_mode = 2'b01;
            wb_src = 2'b10;
            branch = 1'b1;
        end
        LOAD_OP: begin
            alu_src_b = 2'b01;
            mem_read = 1'b1;
            reg_write = 1'b1;
            wb_src = 2'b01;
        end
        STORE_OP: begin
            alu_src_b = 2'b01;
            mem_write = 1'b1;
        end
        IMM_OP: begin
            alu_src_b = 2'b01;
            alu_op_mode = 2'b10;
            reg_write = 1'b1;
        end
        REG_OP: begin
            alu_op_mode = 2'b10;
            reg_write = 1'b1;
        end
        default: begin
            
        end
    endcase
end

endmodule
