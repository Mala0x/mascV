#include <cstdint>
#include <filesystem>
#include <iomanip>
#include <iostream>
#include <vector>

#include "Vmascv_core.h"
#include "verilated.h"
#include "verilated_vcd_c.h"

// Helpers to model combinational Instruction & Data Memory reads
uint32_t read_word(const std::vector<uint32_t>& mem, uint32_t byte_addr) {
    uint32_t word_idx = byte_addr >> 2;
    if (word_idx < mem.size()) {
        return mem[word_idx];
    }
    return 0x00000013; // NOP (addi x0, x0, 0) out-of-bounds fallback
}

// Synchronous byte-enable Data Memory write on rising clock edge
void write_dmem(std::vector<uint32_t>& dmem, uint32_t byte_addr, uint32_t wdata, uint8_t wstrb) {
    uint32_t word_idx = byte_addr >> 2;
    if (word_idx >= dmem.size()) return;

    uint32_t current = dmem[word_idx];
    uint32_t mask = 0;
    if (wstrb & 0x1) mask |= 0x000000FF;
    if (wstrb & 0x2) mask |= 0x0000FF00;
    if (wstrb & 0x4) mask |= 0x00FF0000;
    if (wstrb & 0x8) mask |= 0xFF000000;

    dmem[word_idx] = (current & ~mask) | (wdata & mask);
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    auto* top = new Vmascv_core;
    auto* tfp = new VerilatedVcdC;
    top->trace(tfp, 99);
    std::filesystem::create_directories("sim");
    tfp->open("sim/trace.vcd");

    // 1. Load raw RV32I machine code into Instruction Memory
    std::vector<uint32_t> imem = {
        0x00a00093, // 0x00: addi x1, x0, 10        (x1 = 10)
        0x01400113, // 0x04: addi x2, x0, 20        (x2 = 20)
        0x002081b3, // 0x08: add  x3, x1, x2        (x3 = 30)
        0x00302023, // 0x0C: sw   x3, 0(x0)         (dmem[0] = 30)
        0x00002203, // 0x10: lw   x4, 0(x0)         (x4 = 30)
        0x00300293, // 0x14: addi x5, x0, 3         (x5 = 3 loop counter)
        0xfff28293, // 0x18: addi x5, x5, -1        (loop: x5--)
        0xfe029ee3, // 0x1C: bne  x5, x0, -4        (if x5 != 0, jump to 0x18)
        0x00402223, // 0x20: sw   x4, 4(x0)         (dmem[1] = 30 after loop exits)
        0x0000006f  // 0x24: jal  x0, 0           (halt: jump to self)
    };

    std::vector<uint32_t> dmem(256, 0); // 1 KB Data Memory

    vluint64_t sim_time = 0;

    // 2. Assert synchronous reset for 2 clock cycles
    top->rst = 1;
    top->clk = 0;
    for (int i = 0; i < 4; ++i) {
        top->clk = !top->clk;
        top->imem_rdata = read_word(imem, top->imem_addr);
        top->eval();
        top->dmem_rdata = read_word(dmem, top->dmem_addr);
        top->eval();
        tfp->dump(sim_time++);
    }
    top->rst = 0;

    // 3. Step the core for 25 clock cycles
    const int max_cycles = 25;
    for (int cycle = 0; cycle < max_cycles; ++cycle) {
        // Falling edge: feed combinational IMEM/DMEM read data for current PC
        top->clk = 0;
        top->imem_rdata = read_word(imem, top->imem_addr);
        top->eval();
        top->dmem_rdata = read_word(dmem, top->dmem_addr);
        top->eval();
        tfp->dump(sim_time++);

        // Capture store bus signals right before rising clock edge
        uint32_t store_addr  = top->dmem_addr;
        uint32_t store_data  = top->dmem_wdata;
        uint8_t  store_strb  = top->dmem_wstrb;

        std::cout << "Cycle " << std::setw(2) << cycle
                  << " | PC: 0x" << std::hex << std::setw(2) << std::setfill('0') << top->imem_addr
                  << " | Inst: 0x" << std::setw(8) << top->imem_rdata
                  << std::dec << std::setfill(' ') << "\n";

        // Rising edge: PC, regfile, and DMEM latch new values
        top->clk = 1;
        if (store_strb != 0) {
            write_dmem(dmem, store_addr, store_data, store_strb);
        }
        top->eval();
        tfp->dump(sim_time++);
    }

    // 4. Verify architectural state in Data Memory
    std::cout << "\n--- Verification ---\n";
    std::cout << "dmem[0x00] (expected 30): " << dmem[0] << "\n";
    std::cout << "dmem[0x04] (expected 30): " << dmem[1] << "\n";

    bool passed = (dmem[0] == 30) && (dmem[1] == 30);
    std::cout << (passed ? "[PASS] Core executed arithmetic, load/store, and branch loop.\n"
                         : "[FAIL] Unexpected memory contents.\n");

    tfp->close();
    delete tfp;
    delete top;
    return passed ? 0 : 1;
}