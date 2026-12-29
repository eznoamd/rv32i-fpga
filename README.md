# rv32i-fpga

A simple RISC-V (RV32I) CPU I'm building to learn how processors work.

This is a personal project and a work in progress. For now it only has the circuit, made in [Logisim-evolution](https://github.com/logisim-evolution/logisim-evolution). The idea is to port it to Verilog, run it on a Tang Nano 20K FPGA, and eventually get a small OS running on it.

## Design

- Multicycle, no pipeline (4 to 7 cycles per instruction)
- Control unit is a finite state machine
- Separate instruction and data memories (Harvard structure)
- 1 cycle of read latency to mimic the FPGA block RAM
- ecall, ebreak and invalid opcodes just halt the CPU, and fence is a NOP
- Misaligned memory access is not supported

## Running

Open `circ/rv32i.circ` in Logisim-evolution (made with v5.0.0), load a program into the ROM inside `imem`, and start the clock.

This small example does 10 + 20, stores the result in memory and loads it back into `x4`:

```
v2.0 raw
00a00093 01400113 002081b3 00302023 00002203 00000000
```

## Circuits

### Main
![Main](img/main.png)

### Datapath
![Datapath](img/datapath.png)

### Control unit
![Control unit](img/control_unit.png)

### ALU
![ALU](img/alu.png)

### Registers
![Registers](img/registers.png)

### Program counter
![Program counter](img/pc_circ.png)

### Immediate generator
![Immediate generator](img/imm_generator.png)

### Branch comparator
![Branch comparator](img/branch_cmp.png)

### Instruction memory
![Instruction memory](img/imem.png)

### Data memory
![Data memory](img/dmem.png)

### Store align
![Store align](img/store_align.png)

### Load align
![Load align](img/load_align.png)