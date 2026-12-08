# mascV

**mascV** is a custom RISC-V processor and System-on-Chip (SoC) project targeting a Xilinx FPGA.

---

## Current idea
The core systemverilog code will be rewritten to be a bit nicer. The roadmap will also be rewritten for my newer better thought out idea for this project.

So what is the eventual goal for this project?

The goal for this project is the following:
- Have a functional RV32I cpu implemented in systemverilog that can actually run on my real fpga.
- Write a testsuite where I can test the core without needing to reflash the fpga constantly.
- Write a small riscv bootloader that is loaded directly on the fpga itself and check if it is working.
- Write a sd card driver so I can actually get some real riscv programs loaded from an sd card.
- From there I can kinda do whatever. Only implementing RV32I is the bare minimum and that does not take a ton of size on my fpga this means that I can eventually implement other riscv extensions or other drivers in systemverilog directly.
- If this all works I want this to be my own custom microcontroller that kinda acts like a really simple raspberry pi. Then I will make multiple software projects for my board like a simple operating system.
- Be happy and have a cool project with multiple other projects that I can build on top of this and write drivers for other fun hardware to interface with.

---

## Roadmap

- [ ] **RV32I Base Core & Pipeline (`core/`, `tests/`)**
  - [x] Single-cycle RV32I datapath
    - [x] Program counter (`pc.sv`)
    - [x] 32x32 register file with hardwired `x0` (`regfile.sv`)
    - [x] Immediate generator for I, S, B, U, J formats (`imm_gen.sv`)
    - [x] ALU and ALU control decoder (`alu.sv`, `alu_control.sv`)
    - [x] Branch and jump unit for conditional branches, `JAL`, `JALR` (`branch_unit.sv`)
    - [x] Load/Store unit with byte/halfword/word alignment and strobes (`lsu.sv`)
    - [x] Main opcode control unit (`control_unit.sv`)
    - [x] Top-level core integration (`mascv_core.sv`)
  - [x] Initial Verilator verification
    - [x] C++ core testbench (`tests/tb_core.cpp`)
    - [x] VCD waveform dumping (`sim/trace.vcd`)
  - [ ] CSRs (`Zicsr`) and trap handling
    - [ ] Machine info CSRs (`misa`, `mvendorid`, `marchid`, `mhartid`)
    - [ ] `CSRRW`, `CSRRS`, `CSRRC` and immediate variants
    - [ ] Trap CSRs (`mstatus`, `mtvec`, `mepc`, `mcause`, `mtval`, `mie`, `mip`, `mscratch`)
    - [ ] Synchronous exceptions (illegal instruction, misaligned access, `ECALL`, `EBREAK`) and `MRET`
    - [ ] Hardware counters (`mcycle`, `minstret`)
  - [ ] 5-stage pipeline upgrade
    - [ ] Split datapath into `IF`, `ID`, `EX`, `MEM`, `WB` pipeline registers
    - [ ] Data forwarding unit (`EX->EX` and `MEM->EX` bypasses)
    - [ ] Load-use hazard stall and branch/jump pipeline flush logic
    - [ ] `FENCE` and `FENCE.I` (`Zifencei`) support for hot-reloaded code
    - [ ] Pass `riscv-tests` (`rv32ui-p-*`) compliance suite

- [ ] **`mascTS` Live Testing & Debugging Suite (`mascTS/`)**
  - [ ] Core app & Verilator integration
    - [x] SDL3 + Dear ImGui window, VSync renderer, and `Makefile` setup
    - [ ] Multi-panel docking layout
    - [ ] Link Verilated `Vmascv_core` / `Vmascv_soc` directly into `mascTS`
    - [ ] Simulation clock controls (`Reset`, `Step 1`, `Step N`, `Run/Pause`, clock speed slider)
    - [ ] Expose internal registers, CSRs, and pipeline signals to C++
  - [ ] On-the-fly C & assembly compiler
    - [ ] Program picker scanning directories for `.s`, `.S`, `.c`, and `.elf` files
    - [ ] Invoke `riscv-none-elf-gcc` and `objcopy` from `mascTS` to build programs live
    - [ ] In-app compiler output & error log panel
    - [ ] File watcher to auto-compile and hot-reload memory on file save
    - [ ] ELF symbol & `objdump` parser to map PC addresses back to source lines
  - [ ] Live hardware & memory views
    - [ ] Live register (`x0`–`x31`) and CSR view highlighting recently changed values
    - [ ] Live interactive RAM/ROM hex viewer and byte editor
    - [ ] Live disassembly view tracking `PC` and active pipeline stages
    - [ ] Breakpoints, memory watchpoints, and execution history ring buffer
    - [ ] VCD/FST waveform capture toggle
  - [ ] Virtual SoC peripherals & live monitor
    - [ ] Virtual UART serial console (TX output + keyboard RX input)
    - [ ] Live virtual display monitor rendering SoC VRAM into an SDL3 texture
    - [ ] Virtual GPIO switches, buttons, and LEDs
    - [ ] Virtual I2C / SPI bus inspector and mock slave devices (OLED, EEPROM, sensor)

- [ ] **Extended 32-bit RISC-V ISAs & Custom Opcodes (`core/`)**
  - [ ] `RV32M` (integer multiply & divide)
    - [ ] Multi-cycle ALU stall handshake
    - [ ] Hardware multiplier (`MUL`, `MULH`, `MULHSU`, `MULHU`)
    - [ ] Hardware divider (`DIV`, `DIVU`, `REM`, `REMU` + div-by-zero/overflow rules)
    - [ ] Pass `rv32um-p-*` tests
  - [ ] `RV32C` (16-bit compressed instructions)
    - [ ] 16-bit to 32-bit instruction pre-decoder
    - [ ] Halfword (`pc + 2`) fetch and branch alignment support
    - [ ] Pass `rv32uc-p-*` tests
  - [ ] `RV32A` (atomics for OS locks)
    - [ ] Load-Reserved (`LR.W`) and Store-Conditional (`SC.W`) reservation tracking
    - [ ] Atomic memory ops (`AMOSWAP.W`, `AMOADD.W`, `AMOAND.W`, `AMOOR.W`, `AMOXOR.W`, min/max)
    - [ ] Pass `rv32ua-p-*` tests
  - [ ] Privilege modes & memory protection
    - [ ] Machine (`M`), Supervisor (`S`), and User (`U`) modes + `SRET` and trap delegation
    - [ ] Physical Memory Protection (`PMP`) unit enforcing `R`/`W`/`X` permissions per region
    - [ ] Optional Sv32 virtual memory MMU + TLB
  - [ ] Custom `Xmasc` opcodes (`custom-0` / `custom-1` opcode space)
    - [ ] Define encoding layout and `.insn` C/assembly helper macros
    - [ ] Bit-manipulation ops (`ROL`, `ROR`, `REV8` byte-swap, `CLZ`, `CTZ`, `CPOP`)
    - [ ] Single-cycle `masc.crc32` instruction for fast packet/file checksums
    - [ ] Crypto helper instructions (ChaCha20 quarter-round / SHA-256 sigma helpers)

- [ ] **SoC Interconnect, MMIO & Drivers (`soc/`)**
  - [ ] Bus & memory architecture
    - [ ] Define physical memory map (BootROM, SRAM, VRAM, CLINT, PLIC, MMIO slots)
    - [ ] Wishbone or AXI4-Lite bus interconnect with address decoder and bus-fault timeout
    - [ ] BRAM / SRAM memory controller
    - [ ] Direct-mapped instruction cache (`icache.sv`)
    - [ ] Simple DMA controller for SPI-to-RAM and RAM-to-VRAM copies
  - [ ] Core MMIO peripherals
    - [ ] CLINT timer (`mtime`, `mtimecmp`, `msip`)
    - [ ] PLIC external interrupt controller
    - [ ] UART TX/RX controller with FIFOs and RX interrupt
    - [ ] GPIO controller with direction masks, set/clear registers, and pin interrupts
    - [ ] PWM / timer module for buzzer audio, LEDs, and carrier waves
  - [ ] I2C controller & driver
    - [ ] SystemVerilog `i2c_master.sv`
      - [ ] Programmable clock divider and open-drain `SDA`/`SCL` tristate logic
      - [ ] Byte-level FSM (`START`, `REP_START`, `READ`, `WRITE`, `ACK`/`NACK`, `STOP`, clock stretching)
      - [ ] MMIO register interface + completion interrupt
      - [ ] Verilator testbench with simulated I2C slave
    - [ ] Bare-metal C and RISC-V assembly I2C driver
      - [ ] Low-level read/write register routines
      - [ ] `i2c_scan` bus discovery utility
  - [ ] SPI master controller & HAL
    - [ ] `spi_master.sv` (modes 0–3, clock divider, TX/RX FIFOs, chip-select control)
    - [ ] Clean C/ASM HAL headers for UART, GPIO, Timer, I2C, and SPI

- [ ] **Secure Boot Chain & Hardware Security (`boot/`, `soc/`)**
  - [ ] Hardware security blocks
    - [ ] Ring-oscillator True Random Number Generator (`trng.sv`) with debiasing and health check
    - [ ] Streaming SHA-256 hardware accelerator (`sha256.sv`) over MMIO
    - [ ] Key vault registers and sticky `BOOT_LOCK` bit (locks boot secrets until hard reset)
    - [ ] Tamper / fault trap that wipes session keys on unexpected reset or PMP fault
  - [ ] Stage-0 secure assembly BootROM (`boot/stage0.S`)
    - [ ] Zero all general-purpose registers, mask interrupts, and scrub scratch RAM on reset
    - [ ] Set up canonical register state (`sp`, `gp`, `tp`) and early trap handler (`mtvec`)
    - [ ] Lock BootROM as `R-X` and stack/RAM as non-executable (`RW-`) via PMP
    - [ ] Constant-time assembly helpers (`ct_memeq`, `secure_zero`)
    - [ ] Bake Stage-0 binary into synthesized `bootrom.sv`
  - [ ] Key exchange & verified boot
    - [ ] Signed Stage-1 / OS image header format (magic, version, length, SHA-256, Ed25519 signature)
    - [ ] X25519 ECDH key exchange over UART/I2C for encrypted firmware provisioning
    - [ ] ChaCha20-Poly1305 encrypted firmware upload using negotiated session key
    - [ ] Ed25519 signature + SHA-256 verification against BootROM root public key before jumping
    - [ ] Anti-rollback version check, key cleanup, `BOOT_LOCK` assertion, and jump to Stage-1
  - [ ] Host security tools
    - [ ] Keypair generator and firmware signing CLI (`masc-sign`)
    - [ ] Encrypted UART firmware uploader (`masc-flash`)
    - [ ] Corrupted/forged image rejection tests in `mascTS`

- [ ] **Xilinx FPGA Bring-Up**
  - [ ] Synthesis & timing
    - [ ] Non-GUI Vivado Tcl build script (`Makefile` bitstream target)
    - [ ] Board `.xdc` pin and clock constraints
    - [ ] Xilinx MMCM/PLL clock setup and 2-FF reset synchronizer
    - [ ] Clean Block RAM (`RAMB36E1`) inference for ROM, RAM, and FIFOs
    - [ ] Static timing closure (`WNS >= 0`) at target clock speed
  - [ ] Hardware bring-up
    - [ ] Blink physical board LEDs from RISC-V machine code
    - [ ] Debounced physical buttons and switches wired to GPIO MMIO
    - [ ] Real USB-UART serial output printing BootROM logs on host PC
    - [ ] Xilinx ILA logic analyzer setup for live hardware debugging
    - [ ] Live signed firmware upload over physical UART cable
  - [ ] Storage & expansion on board
    - [ ] Boot autonomously on power-up from onboard QSPI flash
    - [ ] Wire microSD slot over SPI and read/write raw 512-byte sectors
    - [ ] Test real external I2C device (OLED or sensor) with the I2C driver
    - [ ] Hook up external board RAM (DDR via MIG or QSPI PSRAM) for larger OS memory
    - [ ] Expose Pi-style GPIO / I2C / SPI / UART expansion header

- [ ] **Video Controller & Monitor Output (`soc/`)**
  - [ ] Display signal generation
    - [ ] MMCM pixel clock (25.175 MHz 640x480@60Hz or 74.25 MHz 720p)
    - [ ] `video_timing.sv` (`hsync`, `vsync`, active area, `vblank` interrupt)
    - [ ] VGA DAC output or TMDS HDMI/DVI transmitter
    - [ ] Hardware test pattern displayed on a real monitor
    - [ ] Mirror video output stream into `mascTS` live monitor
  - [ ] Text-mode console
    - [ ] 8x16 bitmap font ROM in Block RAM
    - [ ] 80x30 character + color attribute dual-port VRAM
    - [ ] Hardware blinking cursor and zero-copy vertical scroll offset register
    - [ ] C console driver with ANSI color support
  - [ ] Pixel framebuffer & 2D graphics
    - [ ] Indexed-color (8-bpp + 256-color palette RAM) pixel framebuffer
    - [ ] Tear-free page flipping synced to `vblank`
    - [ ] Simple 2D hardware blitter (rect fill, line draw, sprite blit)
    - [ ] Hardware HUD/sprite overlay layer
    - [ ] Small C graphics helper library (`mascgfx`)
  - [ ] Keyboard & navigation input
    - [ ] PS/2 or USB-HID keyboard controller + scancode FIFO & ASCII keymap
    - [ ] 5-way navigation buttons (`UP`, `DOWN`, `LEFT`, `RIGHT`, `OK`, `BACK`)
    - [ ] On-screen Stage-1 boot menu

- [ ] **`mascOS` Custom Operating System (`os/`)**
  - [ ] Kernel basics
    - [ ] Linker script (`kernel.ld`), `crt0.S`, `kprintf`, and register-dump panic screen
    - [ ] Freestanding `libk` (`memcpy`, `strcmp`, `snprintf`, ring buffers, lists)
    - [ ] Physical page tracker and `kmalloc` / `kfree` kernel heap
    - [ ] Full trap-frame save/restore (`trap_entry.S`)
  - [ ] Multitasking & protection
    - [ ] Task control blocks (`task_t`) and `CLINT` timer-driven preemptive scheduler
    - [ ] Per-process memory isolation using PMP (or Sv32 MMU) on context switch
    - [ ] `ECALL` syscall interface (`read`, `write`, `open`, `close`, `ioctl`, `spawn`, `sleep`, `exit`)
    - [ ] Pipes, mutexes, and message queues
  - [ ] Filesystem & program loading
    - [ ] Virtual File System (`VFS`) with `/`, `/dev`, `/proc`, `/sd`
    - [ ] FAT32 read/write driver on top of SPI microSD
    - [ ] `/dev` nodes for console, framebuffer, UART, I2C, GPIO, and hardware TRNG
    - [ ] RV32 ELF loader spawning user-space binaries from SD card
    - [ ] Optional signature check before executing ELF binaries
  - [ ] Userland & shell
    - [ ] Minimal userland C library (`ulibc`)
    - [ ] Interactive `mascSH` shell (history, pipes `|`, redirection `>`, background tasks)
    - [ ] Core CLI tools (`ls`, `cat`, `cp`, `rm`, `ps`, `kill`, `hexdump`, `free`, `uptime`)
    - [ ] Hardware CLI tools (`i2cdetect`, `i2cdump`, `spixfer`, `gpioctl`, `rand`)
    - [ ] On-device text/hex editor and TUI/GUI app launcher

- [ ] **Flipper Zero & Pwnagotchi Hardware/Security Features (`soc/`, `os/`)**
  - [ ] Infrared & Sub-GHz RF
    - [ ] Microsecond pulse capture & replay peripheral (`pulse_trx.sv`)
    - [ ] IR TX/RX hardware + NEC/RC5 remote decoder and transmitter
    - [ ] CC1101 Sub-GHz module over SPI for 315/433/868/915 MHz capture & replay
    - [ ] Live Sub-GHz RSSI spectrum waterfall view on monitor
    - [ ] Save and replay `.ir` and `.sub` captures from SD card
  - [ ] RFID/NFC, 1-Wire & Bus Hacking
    - [ ] PN532 NFC/RFID controller over I2C/SPI for tag UID/data inspection
    - [ ] 1-Wire master for reading iButton / Dallas 1-Wire devices
    - [ ] Interactive Bus Pirate mode for live I2C, SPI, and UART probing
    - [ ] Hardware UART baud-rate & pinout auto-detector
    - [ ] Multi-channel FPGA logic analyzer capturing external pins to RAM + waveform UI
  - [ ] Wi-Fi / BLE co-processor bridge
    - [ ] SPI/UART packet bridge to an ESP32 / nRF radio module
    - [ ] Passive 802.11 beacon/channel monitor and BLE scanner UI
    - [ ] PCAPng frame logger to microSD
    - [ ] Offload frame CRC / hashing to `mascV` custom `Xmasc` & `sha256.sv` hardware
  - [ ] `mascGotchi` autonomous companion
    - [ ] Expressive sprite / ASCII face animations (`awake`, `curious`, `happy`, `bored`, `sleepy`)
    - [ ] Autonomous mood & state machine reacting to RF scans, bus probes, and activity
    - [ ] Persistent XP, level progression, and stats stored on SD card
    - [ ] Status-bar HUD overlay (and optional secondary mini I2C OLED face)
    - [ ] Local IR / Sub-GHz beacon greeting when two `mascV` boards detect each other

- [ ] **Hardening, Testing & Standalone Build (`tests/`, `docs/`)**
  - [ ] Hardware security & fault lab
    - [ ] Cycle-accurate constant-time verification for boot & crypto code
    - [ ] Simulated glitch / instruction-skip fault injector inside `mascTS`
    - [ ] Harden Secure Boot branch checks against single-instruction skips
    - [ ] Hardware shadow return-address stack (`shadow_ras.sv`) to catch stack buffer overflows
    - [ ] Self-hosted vulnerable firmware CTF challenges to test exploits on `mascV`
  - [ ] Automated testing & docs
    - [ ] Single `make test-all` regression runner (unit tests + `riscv-tests` + boot check)
    - [ ] Lockstep differential fuzzer comparing `mascv_core` against Spike / QEMU
    - [ ] Architecture & ISA reference notes (`RV32IMAC`, `Xmasc` opcodes, CSRs, MMIO map)
  - [ ] Standalone cyber-deck hardware
    - [ ] Custom KiCad breakout/hat PCB for video, microSD, RF/IR/NFC, and buttons
    - [ ] LiPo battery circuit + I2C fuel gauge reporting battery level in `mascOS`
    - [ ] Physical hardware RF-kill and flash write-protect switches
    - [ ] 3D-printed handheld / cyber-deck enclosure booting untethered on battery

## Repository Structure

- **[`core/`](core/)** — The RISC-V processor core (instruction execution, registers, and control logic).
- **[`soc/`](soc/)** — Surrounding SoC components and peripherals (such as memory interfaces and UART controllers).
- **[`boot/`](boot/)** — Startup and bootloader logic to initialize the processor and load programs.
- **[`os/`](os/)** — Software, small RISC-V programs, and an eventual operating system built to run on the hardware.
- **[`mascTS/`](mascTS/)** — SDL3 + Dear ImGui live debugging and testing suite.
- **[`tests/`](tests/)** — C++ simulation testbenches using Verilator to test hardware modules.
- **[`docs/`](docs/)** — Design notes, diagrams, and project documentation.
