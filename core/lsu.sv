module lsu (
    input logic [1:0] addr_offset,
    input logic [31:0] rs2_data,
    input logic [31:0] mem_rdata,
    input logic [2:0] funct3,
    input logic mem_write,
    output logic [31:0] mem_wdata,
    output logic [3:0] mem_wstrb,
    output logic [31:0] load_data
);

    logic [7:0] raw_byte;
    logic [15:0] raw_half;

    always_comb begin
    mem_wdata = 32'd0;
    mem_wstrb = 4'b0000;

    if (mem_write) begin
        case (funct3[1:0])
            2'b00: begin // SB: replicate byte to all 4 lanes, strobe 1 lane
                mem_wdata = {4{rs2_data[7:0]}};
                mem_wstrb = 4'b0001 << addr_offset;
            end
            2'b01: begin // SH: replicate halfword to both halves, strobe 2 lanes
                mem_wdata = {2{rs2_data[15:0]}};
                mem_wstrb = addr_offset[1] ? 4'b1100 : 4'b0011;
            end
            2'b10: begin // SW
                mem_wdata = rs2_data;
                mem_wstrb = 4'b1111;
            end
            default: begin
                mem_wdata = 32'd0;
                mem_wstrb = 4'b0000;
            end
        endcase
    end else begin
            mem_wstrb = 4'b0000;
        end

        raw_byte = mem_rdata[{addr_offset, 3'b000} +: 8];
        raw_half = addr_offset[1] ? mem_rdata[31:16] : mem_rdata[15:0];

        case (funct3)
            3'b000: load_data = {{24{raw_byte[7]}}, raw_byte};
            3'b100: load_data = {24'd0, raw_byte};
            3'b001: load_data = {{16{raw_half[15]}}, raw_half};
            3'b101: load_data = {16'd0, raw_half};
            3'b010: load_data = mem_rdata;
            default: load_data = 32'd0;
        endcase

    end

endmodule
