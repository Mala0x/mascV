module alu_control (
    input logic [1:0] alu_op_mode,
    input logic [31:0] inst,
    output logic [3:0] alu_op
);

logic [14:12] funct3;
logic funct7_5;
logic op_5;

always_comb begin

    assign funct3 = inst[14:12];
    assign funct7_5 = inst[30];
    assign op_5 = inst[5];

    case (alu_op_mode)
        2'b00: begin
            alu_op = 4'b0000;
        end 
        2'b01: begin
            alu_op = 4'b0001;
        end
        2'b10: begin
            if ((funct3 == 3'b000) && ~(op_5 && funct7_5)) begin
                alu_op = 4'b0000;
            end else if ((funct3 == 3'b000) && (op_5 && funct7_5)) begin
                alu_op = 4'b0001;
            end else if (funct3 == 3'b001) begin
                alu_op = 4'b0010;
            end else if (funct3 == 3'b010) begin
                alu_op = 4'b0011;
            end else if (funct3 == 3'b011) begin
                alu_op = 4'b0100;
            end else if (funct3 == 3'b100) begin
                alu_op = 4'b0101;
            end else if ((funct3 == 3'b101) && (funct7_5 == 1'b0)) begin
                alu_op = 4'b0110;
            end else if ((funct3 == 3'b101) && (funct7_5 == 1'b1)) begin
                alu_op = 4'b0111;
            end else if (funct3 == 3'b110) begin
                alu_op = 4'b1000;
            end else if (funct3 == 3'b111) begin
                alu_op = 4'b1001;
            end else begin
                alu_op = 4'b0000;
            end
        end
        default: begin
            alu_op = 4'b0000;
        end
    endcase
end

endmodule
