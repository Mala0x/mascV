# mascV RV32I Architecture, Datapath & Opcode Reference

This document maps the RV32I base ISA directly onto the **exact modules, wire names, mux encodings, and bit slices** currently implemented in `mascV` (`core/` and `tests/tb_core.cpp`).

---

## 1. Module Hierarchy & Top-Level Buses (`mascv_core.sv`)

`mascv_core` is a single-cycle core assuming **combinational (0-cycle) instruction and data memory reads** and **synchronous rising-edge writes** to the PC, Register File, and Data Memory.

### Top-Level Ports (`mascv_core`)

| Port | Dir | Width | Internal Connection in `mascv_core.sv` | Purpose |
| :--- | :--- | :---: | :--- | :--- |
| `clk` | `input` | 1 | `u_pc.clk`, `u_regfile.clk` | Rising-edge system clock |
| `rst` | `input` | 1 | `u_pc.rst`, gates `dmem_re`, `u_regfile.we`, `u_lsu.mem_write` | Active-high synchronous reset (`pc <= 32'h0000_0000`) |
| `imem_addr` | `output` | 32 | `assign imem_addr = pc;` | Byte address of instruction to fetch |
| `imem_rdata` | `input` | 32 | Sliced across decode/datapath | Raw 32-bit RV32I instruction word |
| `dmem_addr` | `output` | 32 | `assign dmem_addr = alu_result;` | Byte address for Load/Store |
| `dmem_wdata` | `output` | 32 | `u_lsu.mem_wdata` | Lane-replicated store data |
| `dmem_wstrb` | `output` | 4 | `u_lsu.mem_wstrb` | Active-high per-byte write strobes (`[3:0]`) |
| `dmem_re` | `output` | 1 | `assign dmem_re = mem_read && !rst;` | Data memory read enable |
| `dmem_rdata` | `input` | 32 | `u_lsu.mem_rdata` | Raw 32-bit aligned word read from Data Memory |

### Submodules Instantiated in `mascv_core.sv`

1. `u_pc` (`pc.sv`) — 32-bit Program Counter flip-flop (`pc <= next_pc` on `posedge clk`).
2. `u_control_unit` (`control_unit.sv`) — Main combinational opcode decoder (`imem_rdata[6:0]`).
3. `u_alu_control` (`alu_control.sv`) — Secondary ALU decoder producing 4-bit `alu_op`.
4. `u_regfile` (`regfile.sv`) — 32×32-bit register file (`registers[31:0]`, `x0` hardwired to `0`, combinational reads, rising-edge write).
5. `u_imm_gen` (`imm_gen.sv`) — Sign-extended immediate generator for `I`, `S`, `B`, `U`, `J` formats.
6. `u_alu` (`alu.sv`) — 32-bit arithmetic, shift, bitwise, and set-less-than unit.
7. `u_branch_unit` (`branch_unit.sv`) — Branch comparator + `next_pc` / `pc_plus_4` target generator.
8. `u_lsu` (`lsu.sv`) — Load/Store byte/halfword alignment, write-strobe generator, and load sign/zero extender.
9. *(Unconnected stub)* `zicsr.sv` — Present in `core/zicsr.sv`, not yet instantiated in `mascv_core.sv`.

---

## 2. RV32I Instruction Formats & Bit-Slicing in `mascv_core.sv`

### 2.1 Format Layout (Bits `[31:0]`)

```text
 31          25 24      20 19      15 14  12 11       7 6            0
+--------------+----------+----------+------+----------+--------------+
|    funct7    |   rs2    |   rs1    |funct3|    rd    |    opcode    |  R-type (REG_OP)
+--------------+----------+----------+------+----------+--------------+
|         imm[11:0]       |   rs1    |funct3|    rd    |    opcode    |  I-type (IMM_OP, LOAD_OP, JALR_OP)
+--------------+----------+----------+------+----------+--------------+
|  imm[11:5]   |   rs2    |   rs1    |funct3| imm[4:0] |    opcode    |  S-type (STORE_OP)
+--------------+----------+----------+------+----------+--------------+
| imm[12|10:5] |   rs2    |   rs1    |funct3|imm[4:1|11|    opcode    |  B-type (BRANCH_OP)
+--------------+----------+----------+------+----------+--------------+
|                    imm[31:12]             |    rd    |    opcode    |  U-type (LUI_OP, AUIPC_OP)
+-------------------------------------------+----------+--------------+
|            imm[20|10:1|11|19:12]          |    rd    |    opcode    |  J-type (JAL_OP)
+-------------------------------------------+----------+--------------+
```

### 2.2 Where Every Bit Slice of `imem_rdata` Goes in `mascv_core.sv`

| Instruction Slice | Field Name(s) | Exact Sinks in `mascv_core.sv` | Notes on Usage |
| :--- | :--- | :--- | :--- |
| `imem_rdata[31:0]` | `inst` | `u_imm_gen.inst` | Full instruction passed to `imm_gen`, which inspects `inst[6:0]` and slices `inst[31:7]`. |
| `imem_rdata[6:0]` | `opcode` | `u_control_unit.opcode`<br>`is_jalr` (`imem_rdata[6:0] == 7'b1100111`)<br>`u_imm_gen` (`inst[6:0]`) | Primary opcode. Notice `is_jalr` is decoded inline on line 48 of `mascv_core.sv`. |
| `imem_rdata[5]` | `opcode[5]` | `u_alu_control.op_5` | Distinguishes `REG_OP` (`0110011`, `op_5=1`) from `IMM_OP` (`0010011`, `op_5=0`) so negative `ADDI` immediates with `inst[30]=1` do not trigger `ALU_SUB`. |
| `imem_rdata[11:7]` | `rd` | `u_regfile.rd_addr` | Destination register index (`0`–`31`). Ignored when `reg_write == 0` (e.g., `S`-type and `B`-type reuse `[11:7]` for immediate bits). |
| `imem_rdata[14:12]` | `funct3` | `u_alu_control.funct3`<br>`u_branch_unit.funct3`<br>`u_lsu.funct3` | Selects ALU operation (`IMM`/`REG`), branch condition (`BRANCH`), or byte/halfword/word width & signedness (`LOAD`/`STORE`). |
| `imem_rdata[19:15]` | `rs1` | `u_regfile.rs1_addr` | Source register 1 index. Combinational read drives `rs1_data` every cycle (even for `U`/`J` instructions that don't use `rs1`). |
| `imem_rdata[24:20]` | `rs2` / `shamt` | `u_regfile.rs2_addr` | Source register 2 index. Combinational read drives `rs2_data` (used by `REG_OP`, `BRANCH_OP`, `STORE_OP`). For `SLLI`/`SRLI`/`SRAI`, `imm_out[4:0]` carries `shamt` via `inst[24:20]`. |
| `imem_rdata[30]` | `funct7[5]` | `u_alu_control.funct7_5` | Distinguishes `ADD` (`0`) vs `SUB` (`1`, when `op_5=1`) and `SRL`/`SRLI` (`0`) vs `SRA`/`SRAI` (`1`). **Note:** Other `funct7` bits (`[31]`, `[29:25]`) are not checked by `u_alu_control`. |

### 2.3 Immediate Reconstruction Table (`imm_gen.sv`)

| Format | Opcodes Matched (`inst[6:0]`) | SystemVerilog Concatenation in `imm_gen.sv` | Resulting 32-Bit Value |
| :---: | :--- | :--- | :--- |
| **I-type** | `0000011` (`LOAD`), `0010011` (`IMM`), `1100111` (`JALR`) | `{{21{inst[31]}}, inst[30:20]}` | Sign-extended 12-bit offset/immediate (`[-2048, +2047]`) |
| **S-type** | `0100011` (`STORE`) | `{{21{inst[31]}}, inst[30:25], inst[11:7]}` | Sign-extended 12-bit store offset |
| **B-type** | `1100011` (`BRANCH`) | `{{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0}` | Sign-extended 13-bit byte offset (LSB forced to `0`, range `[-4096, +4094]`) |
| **U-type** | `0010111` (`AUIPC`), `0110111` (`LUI`) | `{inst[31], inst[30:12], 12'b0}` | Upper 20 bits placed in `[31:12]`, lower 12 bits zeroed |
| **J-type** | `1101111` (`JAL`) | `{{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0}` | Sign-extended 21-bit byte offset (LSB forced to `0`, range `[-1 MiB, +1 MiB - 2]`) |
| *Other* | `default` | `32'b0` | Zero fallback |

---

## 3. Main Control Decoder & Multiplexer Truth Tables (`control_unit.sv` & `mascv_core.sv`)

### 3.1 Multiplexer Select Encodings in `mascv_core.sv`

- **`alu_src_a`** (line 100):
  - `1'b0` → `rs1_data`
  - `1'b1` → `pc`
- **`alu_src_b`** (lines 103–108):
  - `2'b00` → `rs2_data`
  - `2'b01` → `imm_out`
  - `2'b10` → `32'd4` *(currently unused by `control_unit.sv` — see Section 6)*
  - `2'b11` (`default`) → `32'd0`
- **`alu_op_mode`** (`alu_control.sv` lines 11–46):
  - `2'b00` → Force `ALU_ADD` (`4'b0000`) for address calculation / PC-relative math
  - `2'b01` → Force `ALU_SUB` (`4'b0001`)
  - `2'b10` → Decode `funct3`, `funct7_5`, and `op_5` for R-type / I-type ALU ops
- **`wb_src`** (lines 148–154):
  - `2'b00` → `alu_result`
  - `2'b01` → `load_data` (from `u_lsu`)
  - `2'b10` → `pc_plus_4` (from `u_branch_unit`)
  - `2'b11` → `imm_out` (from `u_imm_gen`)

### 3.2 Complete `control_unit.sv` Truth Table

| Localparam | `opcode` (`[6:0]`) | `reg_write` | `alu_src_a` | `alu_src_b` | `alu_op_mode` | `mem_read` | `mem_write` | `wb_src` | `branch` | `jump` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `LUI_OP` | `0110111` | `1` | `0` | `01` | `00` | `0` | `0` | `11` | `0` | `0` |
| `AUIPC_OP` | `0010111` | `1` | `1` | `01` | `00` | `0` | `0` | `00` | `0` | `0` |
| `JAL_OP` | `1101111` | `1` | `1` | `01` | `00` | `0` | `0` | `10` | `0` | `1` |
| `JALR_OP` | `1100111` | `1` | `0` | `01` | `00` | `0` | `0` | `10` | `0` | `1` |
| `BRANCH_OP` | `1100011` | `0` | `0` | `00` | `01` | `0` | `0` | `10` | `1` | `0` |
| `LOAD_OP` | `0000011` | `1` | `0` | `01` | `00` | `1` | `0` | `01` | `0` | `0` |
| `STORE_OP` | `0100011` | `0` | `0` | `01` | `00` | `0` | `1` | `00` | `0` | `0` |
| `IMM_OP` | `0010011` | `1` | `0` | `01` | `10` | `0` | `0` | `00` | `0` | `0` |
| `REG_OP` | `0110011` | `1` | `0` | `00` | `10` | `0` | `0` | `00` | `0` | `0` |
| `default` | *(other)* | `0` | `0` | `00` | `00` | `0` | `0` | `00` | `0` | `0` |

### 3.3 Per-Signal & Per-Opcode Rationale ("Why Does Every Signal Have That Value?")

#### Signal-by-Signal Role
- **`reg_write`**: `1` whenever the instruction architecturally writes a destination register `rd` (`LUI`, `AUIPC`, `JAL`, `JALR`, `LOAD`, `IMM`, `REG`); `0` for `BRANCH` and `STORE` (whose bits `[11:7]` hold immediate bits, not `rd`!). Gated with `!rst` in `mascv_core.sv`.
- **`alu_src_a`**: `1` selects `pc` when computing a `PC`-relative sum in the ALU (`AUIPC`, plus `JAL` though `JAL`'s ALU output is unused); `0` selects `rs1_data` for base-register addressing (`LOAD`, `STORE`, `JALR`) and register arithmetic (`IMM`, `REG`, `BRANCH`).
- **`alu_src_b`**: `01` selects `imm_out` whenever an immediate offset or operand enters ALU input B (`LUI`, `AUIPC`, `JAL`, `JALR`, `LOAD`, `STORE`, `IMM`); `00` selects `rs2_data` when comparing/operating on two registers (`REG`, `BRANCH`).
- **`alu_op_mode`**: `00` forces `ALU_ADD` for address/offset addition (`AUIPC`, `LOAD`, `STORE`, `JAL`, `JALR`, `LUI`); `01` forces `ALU_SUB` (`BRANCH`, though `branch_unit` ignores the ALU); `10` delegates decoding to `funct3`/`funct7_5`/`op_5` (`IMM`, `REG`).
- **`mem_read`**: `1` only for `LOAD_OP` to assert `dmem_re` (`mem_read && !rst`); `0` for all other opcodes so non-loads do not trigger memory/MMIO read side-effects.
- **`mem_write`**: `1` only for `STORE_OP` so `u_lsu` asserts non-zero `dmem_wstrb` (when `!rst`); `0` everywhere else to protect Data Memory from spurious writes.
- **`wb_src`**: Selects what lands on `rd_data`: `00` (`alu_result`) for `AUIPC`/`IMM`/`REG`, `01` (`load_data`) for `LOAD`, `10` (`pc_plus_4`) for return-address linkage on `JAL`/`JALR`, and `11` (`imm_out`) to bypass the ALU directly on `LUI`. (Don't-care when `reg_write == 0`.)
- **`branch`**: `1` only on `BRANCH_OP`, allowing `u_branch_unit` to redirect `next_pc` to `pc + imm_out` *if and only if* `branch_taken` is true.
- **`jump`**: `1` on unconditional jumps (`JAL_OP`, `JALR_OP`), forcing `u_branch_unit` to redirect `next_pc` (`(rs1_data + imm_out) & ~32'd1` if `is_jalr`, else `pc + imm_out`).

#### Subtle Quirks in Current `control_unit.sv` Rows (Important!)
- **`LUI_OP`**: Sets `alu_src_b = 2'b01`, making the ALU compute `rs1_data + imm_out`, **but** `wb_src = 2'b11` selects `imm_out` directly, completely ignoring `alu_result`.
- **`JAL_OP` & `JALR_OP`**: Configure the ALU to compute `pc + imm_out` / `rs1_data + imm_out`, **but** `u_branch_unit` computes those exact jump targets with its own internal adders, and `wb_src = 2'b10` selects `pc_plus_4` from `u_branch_unit`. Thus `alu_result` is unused on jumps.
- **`BRANCH_OP`**: Sets `alu_op_mode = 2'b01` (`ALU_SUB`) and `wb_src = 2'b10`, **but** `u_branch_unit` performs its own comparisons directly on `rs1_data` and `rs2_data` (`alu_zero` is unconnected), and `reg_write = 0` makes `wb_src = 2'b10` a don't-care.

---

## 4. ALU Control, 4-Bit `alu_op` Encoding & LSU Rules

### 4.1 4-Bit `alu_op` Encoding (`alu_control.sv` → `alu.sv`)

| `alu_op` | Localparam in `alu.sv` | How `alu_control.sv` Selects It | Operation in `alu.sv` (`rd = ...`) | RV32I Instructions |
| :---: | :--- | :--- | :--- | :--- |
| `4'b0000` | `ALU_ADD` | `alu_op_mode == 2'b00`, OR (`2'b10` & `funct3 == 3'b000` & `~(op_5 && funct7_5)`) | `input_1 + input_2` | `ADD`, `ADDI`, `AUIPC`, `LOAD`s, `STORE`s |
| `4'b0001` | `ALU_SUB` | `alu_op_mode == 2'b01`, OR (`2'b10` & `funct3 == 3'b000` & `(op_5 && funct7_5)`) | `input_1 - input_2` | `SUB` *(and unused `BRANCH` ALU op)* |
| `4'b0010` | `ALU_SLL` | `alu_op_mode == 2'b10` & `funct3 == 3'b001` | `input_1 << input_2[4:0]` | `SLL`, `SLLI` |
| `4'b0011` | `ALU_SLT` | `alu_op_mode == 2'b10` & `funct3 == 3'b010` | `{31'd0, $signed(input_1) < $signed(input_2)}` | `SLT`, `SLTI` |
| `4'b0100` | `ALU_SLTU` | `alu_op_mode == 2'b10` & `funct3 == 3'b011` | `{31'd0, input_1 < input_2}` | `SLTU`, `SLTIU` |
| `4'b0101` | `ALU_XOR` | `alu_op_mode == 2'b10` & `funct3 == 3'b100` | `input_1 ^ input_2` | `XOR`, `XORI` |
| `4'b0110` | `ALU_SRL` | `alu_op_mode == 2'b10` & `funct3 == 3'b101` & `funct7_5 == 1'b0` | `input_1 >> input_2[4:0]` | `SRL`, `SRLI` |
| `4'b0111` | `ALU_SRA` | `alu_op_mode == 2'b10` & `funct3 == 3'b101` & `funct7_5 == 1'b1` | `$unsigned($signed(input_1) >>> input_2[4:0])` | `SRA`, `SRAI` |
| `4'b1000` | `ALU_OR` | `alu_op_mode == 2'b10` & `funct3 == 3'b110` | `input_1 \| input_2` | `OR`, `ORI` |
| `4'b1001` | `ALU_AND` | `alu_op_mode == 2'b10` & `funct3 == 3'b111` | `input_1 & input_2` | `AND`, `ANDI` |
| *(other)* | `default` | Unassigned 4-bit codes (`1010`–`1111`) | `32'd0` | None |

### 4.2 Branch Comparator & `next_pc` Rules (`branch_unit.sv`)

| `funct3` | Instruction | `branch_taken` Expression |
| :---: | :--- | :--- |
| `3'b000` | `BEQ` | `rs1_data == rs2_data` |
| `3'b001` | `BNE` | `rs1_data != rs2_data` |
| `3'b100` | `BLT` | `$signed(rs1_data) < $signed(rs2_data)` |
| `3'b101` | `BGE` | `$signed(rs1_data) >= $signed(rs2_data)` |
| `3'b110` | `BLTU` | `rs1_data < rs2_data` |
| `3'b111` | `BGEU` | `rs1_data >= rs2_data` |

**`next_pc` Priority Mux (`branch_unit.sv` lines 28–34):**
1. `if (jump && is_jalr)` → `(rs1_data + imm_out) & ~32'd1` *(clears LSB per RV32I `JALR` spec)*
2. `else if (jump || (branch && branch_taken))` → `pc + imm_out`
3. `else` → `pc_plus_4` (`pc + 32'd4`)

### 4.3 Load/Store Unit (`lsu.sv`) Byte-Strobe & Extension Rules

`u_lsu` receives `addr_offset = alu_result[1:0]` (the byte offset within a 32-bit little-endian word).

#### Store Path (`when mem_write && !rst == 1`)

| Instruction | `funct3[1:0]` | `addr_offset` (`[1:0]`) | `mem_wdata` (Lane Replication) | `mem_wstrb` (`[3:0]`) | Active Byte Lanes Written |
| :--- | :---: | :---: | :--- | :---: | :--- |
| `SB` | `2'b00` | `00` | `{4{rs2_data[7:0]}}` | `4'b0001` | `dmem[7:0]` |
| `SB` | `2'b00` | `01` | `{4{rs2_data[7:0]}}` | `4'b0010` | `dmem[15:8]` |
| `SB` | `2'b00` | `10` | `{4{rs2_data[7:0]}}` | `4'b0100` | `dmem[23:16]` |
| `SB` | `2'b00` | `11` | `{4{rs2_data[7:0]}}` | `4'b1000` | `dmem[31:24]` |
| `SH` | `2'b01` | `0x` (`addr_offset[1]==0`) | `{2{rs2_data[15:0]}}` | `4'b0011` | `dmem[15:0]` |
| `SH` | `2'b01` | `1x` (`addr_offset[1]==1`) | `{2{rs2_data[15:0]}}` | `4'b1100` | `dmem[31:16]` |
| `SW` | `2'b10` | `xx` | `rs2_data[31:0]` | `4'b1111` | `dmem[31:0]` |
| *(non-store)* | — | — | `32'd0` | `4'b0000` | None |

#### Load Path (Combinational Extraction from `dmem_rdata`)

First, `lsu.sv` extracts a sub-word lane using `addr_offset`:
- `raw_byte = mem_rdata[{addr_offset, 3'b000} +: 8];` → selects `[7:0]`, `[15:8]`, `[23:16]`, or `[31:24]` (`addr_offset * 8`).
- `raw_half = addr_offset[1] ? mem_rdata[31:16] : mem_rdata[15:0];` → selects lower or upper 16-bit halfword.

Then `funct3` formats `load_data`:

| Instruction | `funct3` | Extension Rule in `lsu.sv` | Description |
| :--- | :---: | :--- | :--- |
| `LB` | `3'b000` | `{{24{raw_byte[7]}}, raw_byte}` | Sign-extend 8-bit byte from bit 7 |
| `LBU` | `3'b100` | `{24'd0, raw_byte}` | Zero-extend 8-bit byte |
| `LH` | `3'b001` | `{{16{raw_half[15]}}, raw_half}` | Sign-extend 16-bit halfword from bit 15 |
| `LHU` | `3'b101` | `{16'd0, raw_half}` | Zero-extend 16-bit halfword |
| `LW` | `3'b010` | `mem_rdata` | Full 32-bit word unmodified |
| `default` | *(other)* | `32'd0` | Fallback zero |

---

## 5. Single-Cycle Datapath Trace: `lw x4, 0(x0)` (`0x00002203` at `PC = 0x10`)

Below is the exact chronological signal trace of instruction #5 from `tests/tb_core.cpp` (`0x00002203`, right after `sw x3, 0(x0)` stored `30` into `dmem[0]`):

1. **Clock Edge Start (`posedge clk` entering Cycle 4):**
   - `u_pc` latches `pc <= 32'h0000_0010` (with `rst == 0`).
   - `imem_addr` (`= pc`) immediately becomes `32'h0000_0010`.
2. **Instruction Fetch (Combinational IMEM):**
   - Testbench/IMEM returns `imem_rdata = 32'h0000_2203` (`000000000000_00000_010_00100_0000011`).
   - Bit slices settle simultaneously:
     - `opcode` = `imem_rdata[6:0]` = `7'b0000011` (`LOAD_OP`)
     - `rd_addr` = `imem_rdata[11:7]` = `5'd4` (`x4`)
     - `funct3` = `imem_rdata[14:12]` = `3'b010` (`LW`)
     - `rs1_addr` = `imem_rdata[19:15]` = `5'd0` (`x0`)
     - `rs2_addr` = `imem_rdata[24:20]` = `5'd0` (`x0`)
     - `is_jalr` = `1'b0` (`7'b0000011 != 7'b1100111`)
3. **Decode, Register Read & Immediate Generation (Combinational):**
   - `u_control_unit` matches `LOAD_OP`:
     - `reg_write = 1`, `alu_src_a = 0`, `alu_src_b = 2'b01`, `alu_op_mode = 2'b00`, `mem_read = 1`, `mem_write = 0`, `wb_src = 2'b01`, `branch = 0`, `jump = 0`.
   - `u_regfile` reads `rs1_addr = 0` → hardwired `rs1_data = 32'h0000_0000`.
   - `u_imm_gen` matches `7'b0000011` (I-type) → sign-extends `inst[31:20]` (`12'h000`) to `imm_out = 32'h0000_0000`.
   - `u_alu_control` sees `alu_op_mode = 2'b00` → outputs `alu_op = 4'b0000` (`ALU_ADD`).
4. **Execute / Address Generation (Combinational):**
   - `alu_in_a` mux (`alu_src_a == 0`) selects `rs1_data` = `32'h0000_0000`.
   - `alu_in_b` mux (`alu_src_b == 2'b01`) selects `imm_out` = `32'h0000_0000`.
   - `u_alu` computes `alu_result = 32'h0000_0000 + 32'h0000_0000 = 32'h0000_0000`.
   - In parallel, `u_branch_unit` computes `pc_plus_4 = 32'h0000_0014`; since `jump == 0` and `branch == 0`, `next_pc = 32'h0000_0014`.
5. **Memory Access & LSU Formatting (Combinational):**
   - `dmem_addr` (`= alu_result`) drives `32'h0000_0000`; `dmem_re` (`= mem_read && !rst`) asserts `1'b1`.
   - `u_lsu` sees `mem_write == 0`, keeping `dmem_wstrb = 4'b0000`.
   - Data Memory returns `dmem_rdata = 32'd30` (`32'h0000_001e`).
   - `u_lsu` sees `funct3 = 3'b010` (`LW`) → drives `load_data = 32'h0000_001e`.
6. **Write-Back Setup & Next Clock Edge (`posedge clk` entering Cycle 5):**
   - Write-back mux (`wb_src == 2'b01`) selects `rd_data = load_data = 32'h0000_001e`.
   - On the rising edge of `clk`:
     - `u_regfile` sees `we = (reg_write && !rst) = 1` and `rd_addr = 5'd4 != 0`, latching `registers[4] <= 32'd30`.
     - `u_pc` latches `pc <= next_pc` (`32'h0000_0014`).

---

## 6. Repo Audit Findings (Unfinished Pieces, Redundant Logic & Subtle Bugs)

*(Per workspace rules, none of these have been modified—these are documented for your review as you take ownership of the RTL.)*

### 6.1 Unfinished / Unconnected Hardware
1. **Empty `zicsr.sv` Stub & `README.md` Mismatch:**
   - `README.md` checks off Machine info CSRs (`misa`, `mvendorid`, `marchid`, `mhartid`), **but `core/zicsr.sv` has empty `always_comb` and `always_ff` blocks** and is not instantiated in `mascv_core.sv`.
   - Port gap to watch when you implement `zicsr.sv`: `zicsr` currently takes `input logic [19:15] rs1` (the 5-bit instruction field, useful as `uimm` for `CSRRWI`/`CSRRSI`/`CSRRCI`), **not** the 32-bit `rs1_data` value from `regfile` needed by `CSRRW`/`CSRRS`/`CSRRC`.
   - Multiplexer gap: all four encodings of 2-bit `wb_src` (`00`, `01`, `10`, `11`) in `mascv_core.sv` are already occupied, so adding `csr_rdata` write-back will require either widening `wb_src` or freeing up `2'b11` (`LUI`).
2. **Missing Base RV32I `SYSTEM` (`1110011`) and `FENCE` (`0001111`) Decode:**
   - `control_unit.sv` decodes 9 of the 11 RV32I base opcodes. `FENCE` and `SYSTEM` (`ECALL`, `EBREAK`, `CSRR*`) fall into `default:` and silently execute as `NOP`s, as do all illegal instructions.

### 6.2 Dead / Redundant Hardware in `mascv_core.sv` & `control_unit.sv`
3. **`alu_zero` Is Dead Logic:**
   - `alu.sv` computes `zero = (rd == 32'd0)` and `control_unit.sv` sets `alu_op_mode = 2'b01` (`ALU_SUB`) on `BRANCH_OP`, **but `branch_unit.sv` has its own full comparator on `rs1_data` and `rs2_data`**, so `alu_zero` is suppressed with `/* verilator lint_off UNUSEDSIGNAL */` and never read.
4. **`alu_src_b == 2'b10` (`32'd4`) Is Dead Hardware:**
   - `mascv_core.sv` line 106 provides `32'd4` as an ALU input option, **but `control_unit.sv` never outputs `alu_src_b = 2'b10`** (`pc_plus_4` is computed inside `branch_unit.sv` instead).
5. **Duplicate Target Adders & Unused Control Settings:**
   - `JAL_OP` and `JALR_OP` set `alu_src_a`/`alu_src_b` to compute jump targets in `u_alu`, while `u_branch_unit` computes the exact same sums (`pc + imm_out` and `(rs1_data + imm_out) & ~32'd1`) with separate adders.
   - `LUI_OP` sets `alu_src_b = 2'b01` even though `wb_src = 2'b11` bypasses the ALU.
   - `BRANCH_OP` sets `wb_src = 2'b10` even though `reg_write = 1'b0`.
6. **Split Opcode Decoding (`is_jalr`):**
   - `is_jalr` is decoded directly on `imem_rdata[6:0]` inside `mascv_core.sv` (line 48) rather than inside `control_unit.sv`.

### 6.3 Subtle Corner Cases & FPGA Target Considerations
7. **Partial `funct7` Decoding in `alu_control.sv`:**
   - `alu_control.sv` only checks bit 30 (`funct7_5`) and ignores `imem_rdata[31]` and `imem_rdata[29:25]`. Valid RV32I code works, **but** any `RV32M` instruction (`funct7 = 7'b0000001`, where `funct7_5 == 0`) or malformed `SLLI`/`SRLI` immediate will silently execute as `ADD`/`SLL`/`SRL`/etc. instead of trapping.
   - Minor port style note: `alu_control.sv` declares `input logic [14:12] funct3` instead of `[2:0]`.
8. **Silent Masking of Misaligned Loads, Stores & Jumps:**
   - `lsu.sv` ignores `addr_offset[0]` on `LH`/`LHU`/`SH` and ignores `addr_offset[1:0]` on `LW`/`SW`; `branch_unit.sv` does not check `next_pc[1:0] != 2'b00` (required when `RV32C` is absent).
9. **Arty S7 FPGA Memory Architecture Warning (Combinational vs. Synchronous BRAM):**
   - `mascv_core.sv` and `tests/tb_core.cpp` assume **0-cycle combinational reads** for both `imem_rdata` and `dmem_rdata`. On a Xilinx Spartan-7 (Arty S7), dedicated Block RAM (`RAMB36E1`) **requires a clock edge to read** (1-cycle latency). A purely single-cycle core with combinational memory ports forces Vivado to infer LUTRAM instead of Block RAM unless you move to a multi-cycle/pipelined fetch/load scheme or clock-phase trick.
10. **Testbench Coverage Gaps (`tests/tb_core.cpp`):**
    - `tb_core.cpp` ignores `top->dmem_re` and only exercises 6 instructions (`addi`, `add`, `sw`, `lw`, `bne`, `jal`). Upper immediates (`lui`, `auipc`), indirect jumps (`jalr`), shifts/compares/logic ops, sub-word loads/stores (`lb`/`lbu`/`lh`/`lhu`/`sb`/`sh`), and `x0` overwrite protection are currently untested.
