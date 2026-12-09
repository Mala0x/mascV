# mascV

**mascV** is a from-scratch RISC-V processor, System-on-Chip (SoC), testing suite, and software ecosystem built on a **Digilent Arty S7-25** (Xilinx Spartan-7 `XC7S25` FPGA).

The goal of `mascV` is to build a complete computer from the logic-gate/RTL level all the way up to operating systems and standalone applications—essentially a **self-designed, FPGA-based mini Raspberry Pi**. Once the core hardware and bootloader live on the FPGA, swapping the software on the SD card can turn the board into completely different machines: a bare-metal microcontroller, a custom operating system (`mascOS`), a dedicated hardware appliance (like an iPod-style music player or radio/network node), or eventually a Linux system running in the board's 256 MB of DDR3L RAM.

---

## Target Hardware: Digilent Arty S7-25

- **FPGA:** Xilinx Spartan-7 (`XC7S25-CSGA324`) — ~23k logic cells (~14.6k LUTs), **~202 KB internal Block RAM**, 80 DSP48E1 slices
- **External Memory:** **256 MB DDR3L SDRAM** + **16 MB Quad-SPI Flash** (bitstream + persistent firmware)
- **Interfaces:** Onboard USB-UART / JTAG bridge, 4 Pmod ports, Arduino/chipKIT shield header, buttons, switches, and mono/RGB LEDs

---

## Design Philosophy

1. **Built to understand every wire:** The RTL and system software are written by hand against the RISC-V specifications rather than treated as black-box IP, keeping the architecture clean, explainable, and designed for real FPGA hardware constraints (like synchronous Block RAM timing).
2. **Test fast in simulation, run for real on silicon:** `mascTS` (mascTestSuite) provides a fast Verilator-backed workflow—starting as a CLI runner and growing into an SDL3 + Dear ImGui live visual debugger—so software and RTL changes can be tested in milliseconds without waiting on Vivado synthesis.
3. **Software first, hardware acceleration second:** With minimal MMIO (GPIO + cycle timer), protocols can be prototyped in RISC-V C/assembly first (bit-banging) and promoted into dedicated SystemVerilog controllers or custom RISC-V instructions when speed, interrupts, or autonomous operation matter.

---

## Main Roadmap

> *High-level engineering phases for the project. Sub-tasks, custom instruction experiments, and specific peripheral/software builds will be expanded here as each phase takes shape.*

### Phase 1 — Clean-Slate RV32I Core & `mascTS` CLI (`core/`, `mascTS/`, `tests/`)
- [ ] Redesign and rewrite the `RV32I` core from scratch with clean structure, naming, and synchronous FPGA BRAM-ready memory interfaces
- [ ] Build the `mascTS` CLI foundation: compile RISC-V `.s` / `.c` programs on the fly, run them against the Verilated core, inspect state, and run automated compliance tests
- [ ] Document the core datapath, memory timing, and design decisions in `docs/`

### Phase 2 — Arty S7-25 Bring-Up, MMIO & SD Bootloader (`soc/`, `boot/`)
- [ ] Define the physical memory map and minimal MMIO interconnect (Block RAM, timer/counter, GPIO, UART)
- [ ] Bring up the core on the physical Arty S7-25 (Vivado build flow, clock/reset setup, blinking LEDs, and serial output over USB-UART)
- [ ] Write an on-chip RISC-V bootloader stored directly on the FPGA / QSPI flash
- [ ] Implement SPI + microSD card support to load and run real RISC-V programs from an SD card without reflashing the FPGA

### Phase 3 — Full Computer SoC, `mascTS` Visual Debugger & Custom Extensions (`core/`, `soc/`, `mascTS/`)
- [ ] Core upgrades: `Zicsr` traps & interrupts, hardware timers, `RV32M` multiply/divide (using Spartan-7 DSP slices), and pipeline/cache improvements
- [ ] Unlock the onboard **256 MB DDR3L RAM** for large programs and operating systems
- [ ] Expand `mascTS` from CLI into the live SDL3 + Dear ImGui visual debugger (registers, memory editor, disassembly, virtual peripherals)
- [ ] Hardware vs. software peripheral expansion (screens, audio, I2C/SPI controllers, networking/radio modules)
- [ ] Custom ISA extensions & domain-specific instructions *(to be detailed)*

### Phase 4 — Multi-Personality Software Platform (`os/`)
With a stable SoC and SD card boot flow, build distinct software stacks targeting `mascV`:
- [ ] **`mascOS`:** Custom operating system with multitasking, filesystem support, shell, and hardware utilities built specifically for this SoC
- [ ] **Standalone Hardware Appliances:** Dedicated embedded builds (e.g., an iPod-style digital audio player, custom display/UI gadgets, or radio/networking tools)
- [ ] **Linux on `mascV`:** Add `RV32A` atomics, privilege modes (`M`/`S`/`U`), and `Sv32` virtual memory (MMU) to boot a real RISC-V Linux kernel in DDR3L

---

## Repository Structure

- **[`core/`](core/)** — The RISC-V processor core (datapath, control logic, and ISA extensions).
- **[`soc/`](soc/)** — SoC interconnect, memory controllers, and MMIO hardware peripherals.
- **[`boot/`](boot/)** — First-stage bootloader and firmware loading utilities.
- **[`os/`](os/)** — Bare-metal software libraries, standalone appliances, and `mascOS`.
- **[`mascTS/`](mascTS/)** — `mascTestSuite`: Verilator-based CLI test runner and SDL3 + Dear ImGui live debugger.
- **[`tests/`](tests/)** — Hardware module testbenches and ISA verification tests.
- **[`docs/`](docs/)** — Architecture notes, memory maps, and design rules.
