# UART-CRC-FIFO ASIC Implementation

**Project:** Design and ASIC Physical Implementation of a Low-Power UART Controller with FIFO and CRC-Based Error Detection  
**Team:** Team 10 — Electronics and Communication Engineering  
**Technology platform:** SKY130HD  
**RTL / physical-design tools:** Verilog HDL, Icarus Verilog, Yosys, OpenROAD-flow-scripts, KLayout

## Overview

This repository contains the Verilog RTL, testbenches, simulation waveforms, selected OpenROAD logs and reports, the final GDSII layout, and project presentation evidence for the UART + FIFO + CRC design.

The design integrates:
- UART transmit and receive logic.
- A 16-entry × 8-bit FIFO buffer.
- CRC-8/ATM generation and checking (polynomial `0x07`).
- An integrated top-level controller.
- An RTL-to-GDSII implementation flow targeting SKY130HD.

## Repository layout

```text
RTL/                         Verilog design source files
Testbenches/                 Module-level and integrated testbenches
Simulation_Results/
  Waveforms/                 VCD waveform files
  Logs/                      Integration test output
OpenROAD/
  Config/                    config.mk and constraint.sdc
  Logs/                      Selected flow logs and JSON reports
  Reports/                   Selected synthesis, placement, routing and timing reports
Physical_Design/
  GDSII/                     Final 6_final.gds
  DRC/                       Reserved for the KLayout DRC report database
  Screenshots/               Evidence images extracted from the final presentation
Documentation/               Final presentation and project report
```

## RTL modules

| File | Purpose |
|---|---|
| `uart.v` | UART transmitter and receiver |
| `fifo.v` | 16 × 8 FIFO buffer |
| `crc8.v` | CRC-8/ATM calculation |
| `crc8_checker.v` | CRC validation |
| `uart_crc_fifo_top.v` | Integrated top-level design |

## Simulation

The testbench sources are under `Testbenches/`. Example commands (run from the repository root; adjust file names if module interfaces change):

```bash
iverilog -g2012 -o uart_test RTL/uart.v Testbenches/UART/uart_tb.v
vvp uart_test
```

```bash
iverilog -g2012 -o fifo_test RTL/fifo.v Testbenches/FIFO/fifo_tb.v
vvp fifo_test
```

```bash
iverilog -g2012 -o crc_test RTL/crc8.v RTL/crc8_checker.v Testbenches/CRC/crc8_tb.v Testbenches/CRC/crc8_checker_tb.v
vvp crc_test
```

For waveform inspection, open a `.vcd` file with GTKWave:

```bash
gtkwave Simulation_Results/Waveforms/integrated_uart_crc_fifo.vcd
```

The VCD files are retained as simulation evidence; they are not substitutes for rerunning the testbenches.

## OpenROAD configuration and physical-design evidence

- `OpenROAD/Config/config.mk` contains the design configuration.
- `OpenROAD/Config/constraint.sdc` contains the supplied timing constraints.
- `OpenROAD/Logs/` and `OpenROAD/Reports/` contain selected outputs from the submitted flow.
- `Physical_Design/GDSII/6_final.gds` is the submitted final layout.
- `Physical_Design/Screenshots/` contains figures extracted from the final project presentation.

The exact OpenROAD-flow-scripts version, platform installation, PDK setup and environment are not bundled. Re-running the flow requires a compatible OpenROAD-flow-scripts installation and a properly installed SKY130HD platform.

## Reported results

The final presentation reports the following implementation figures:
- Yosys synthesized cell count: 790.
- Yosys mapped synthesis area: approximately 11,183.23 µm².
- Final standard-cell area: approximately 12,852.3 µm².
- Core utilization: approximately 35.02%.
- Estimated total power: approximately 0.1375 mW.

These are reported tool outputs from this project run, not independent silicon measurements. Timing figures in the presentation use the supplied SDC constraints; verify the TX/RX clock definitions and rerun timing analysis before treating them as final sign-off results.

## Verification and limitations

- The project presentation includes simulation waveforms, physical-design views, and a KLayout DRC summary.
- The presentation reports zero items for the selected SKY130HD KLayout DRC run. This should not be interpreted as foundry sign-off certification.
- LVS sign-off is not included in this repository package. Do not describe LVS as passed unless a valid top-level LVS report is added.
- The SDC and timing results should be reviewed before making final performance claims.
- No percentage area or power improvement is claimed because a comparable baseline implementation is not included.

## Team

- Aarya S — 
- Akshay N Murthy — 
- Ganesh Kulkarni — 
- Manoj A — 

**Guide:** Dr. Vikash Kumar, Assistant Professor, Department of ECE.

## Notes

This repository is an academic project archive. Please check the licensing terms of all third-party tools, technology files and standard-cell libraries separately. The SKY130 PDK and third-party platform/library files are intentionally not redistributed here.
