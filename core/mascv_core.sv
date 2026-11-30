module mascv_core (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] imem_addr,
    input  logic [31:0] imem_rdata,
    output logic [31:0] dmem_addr,
    output logic [31:0] dmem_wdata,
    output logic [3:0]  dmem_wstrb,
    output logic        dmem_re,
    input  logic [31:0] dmem_rdata
);

    // Program Counter & Next-PC signals
    logic [31:0] pc;
    logic [31:0] next_pc;
    logic [31:0] pc_plus_4;

    // Control signals
    logic        reg_write;
    logic        alu_src_a;
    logic [1:0]  alu_src_b;
    logic [1:0]  alu_op_mode;
    /* verilator lint_off UNUSEDSIGNAL */
    logic alu_zero;
    /* verilator lint_on UNUSEDSIGNAL */
    logic        mem_read;
    logic        mem_write;
    logic [1:0]  wb_src;
    logic        branch;
    logic        jump;
    logic        is_jalr;

    // Datapath buses
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] rd_data;
    logic [31:0] imm_out;
    logic [3:0]  alu_op;
    logic [31:0] alu_in_a;
    logic [31:0] alu_in_b;
    logic [31:0] alu_result;
    logic [31:0] load_data;

    // Top-level memory bus & instruction field assignments
    assign imem_addr = pc;
    assign dmem_addr = alu_result;
    assign dmem_re   = mem_read && !rst;
    assign is_jalr   = (imem_rdata[6:0] == 7'b1100111);

    // 1. Program Counter
    pc u_pc (
        .clk    (clk),
        .rst    (rst),
        .next_pc(next_pc),
        .pc     (pc)
    );

    // 2. Main Control Decoder
    control_unit u_control_unit (
        .opcode     (imem_rdata[6:0]),
        .reg_write  (reg_write),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .alu_op_mode(alu_op_mode),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .wb_src     (wb_src),
        .branch     (branch),
        .jump       (jump)
    );

    // 3. ALU Control
    alu_control u_alu_control (
        .alu_op_mode(alu_op_mode),
        .funct3(imem_rdata[14:12]),
        .funct7_5(imem_rdata[30]),
        .op_5(imem_rdata[5]),
        .alu_op     (alu_op)
    );

    // 4. Register File
    regfile u_regfile (
        .clk     (clk),
        .rs1_addr(imem_rdata[19:15]),
        .rs2_addr(imem_rdata[24:20]),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .rd_addr (imem_rdata[11:7]),
        .rd_data (rd_data),
        .we      (reg_write && !rst)
    );

    // 5. Immediate Generator
    imm_gen u_imm_gen (
        .inst   (imem_rdata),
        .imm_out(imm_out)
    );

    // ALU Operand Multiplexers
    assign alu_in_a = alu_src_a ? pc : rs1_data;

    always_comb begin
        case (alu_src_b)
            2'b00:   alu_in_b = rs2_data;
            2'b01:   alu_in_b = imm_out;
            2'b10:   alu_in_b = 32'd4;
            default: alu_in_b = 32'd0;
        endcase
    end

    // 6. Arithmetic Logic Unit
    alu u_alu (
        .input_1     (alu_in_a),
        .input_2     (alu_in_b),
        .alu_op(alu_op),
        .rd(alu_result),
        .zero (alu_zero)
    );

    // 7. Branch & Next-PC Unit
    branch_unit u_branch_unit (
        .pc       (pc),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data),
        .imm_out  (imm_out),
        .funct3   (imem_rdata[14:12]),
        .branch   (branch),
        .jump     (jump),
        .is_jalr  (is_jalr),
        .next_pc  (next_pc),
        .pc_plus_4(pc_plus_4)
    );

    // 8. Load/Store Unit
    lsu u_lsu (
        .addr_offset(alu_result[1:0]),
        .rs2_data   (rs2_data),
        .mem_rdata  (dmem_rdata),
        .funct3     (imem_rdata[14:12]),
        .mem_write  (mem_write && !rst),
        .mem_wdata  (dmem_wdata),
        .mem_wstrb  (dmem_wstrb),
        .load_data  (load_data)
    );

    // Write-Back Multiplexer
    always_comb begin
        case (wb_src)
            2'b00:   rd_data = alu_result;
            2'b01:   rd_data = load_data;
            2'b10:   rd_data = pc_plus_4;
            2'b11:   rd_data = imm_out;
            default: rd_data = 32'd0;
        endcase
    end

endmodule
