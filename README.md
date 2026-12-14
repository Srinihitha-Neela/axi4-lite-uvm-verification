
# AXI4-Lite RTL Design and UVM Verification

## Project Overview

This project focuses on the RTL design and functional verification of an AXI4-Lite Master and Slave using SystemVerilog and Universal Verification Methodology (UVM).

The project implements a modular verification environment incorporating transaction-based stimulus generation, configurable UVM agents, reference model-based checking, scoreboards, SystemVerilog Assertions (SVA), and functional coverage.

Both the AXI4-Lite Master and Slave are targeted for verification using dedicated testbench configurations.

## Project Objectives

- Design AXI4-Lite Master and Slave modules using synthesizable SystemVerilog.
- Develop a modular and reusable UVM verification environment.
- Verify AXI4-Lite read and write transactions.
- Verify VALID/READY handshake mechanisms.
- Implement automated functional checking using a reference model and scoreboard.
- Perform assertion-based protocol verification.
- Measure functional coverage to evaluate verification completeness.

## AXI4-Lite Protocol

AXI4-Lite is a lightweight memory-mapped communication protocol commonly used for register access and communication between components in System-on-Chip (SoC) designs.

The protocol consists of five independent channels:

| Channel | Description |
|---------|-------------|
| AW | Write Address Channel |
| W | Write Data Channel |
| B | Write Response Channel |
| AR | Read Address Channel |
| R | Read Data Channel |

Each channel uses a VALID/READY handshake mechanism for data transfer.

## RTL Design

### AXI4-Lite Master

The master module initiates read and write transactions through the AXI4-Lite interface.

Key features:

- Read and write transaction generation
- Command and response interface
- Write address and write data handling
- Read address and read data handling
- VALID/READY handshake management
- Write and read response handling
- Write strobe support
- Reset handling

### AXI4-Lite Slave

The slave module receives AXI4-Lite transactions and performs the corresponding read and write operations.

Key features:

- Memory-mapped read and write operations
- AXI4-Lite channel handshake handling
- Write response generation
- Read data and response generation
- Reset handling

## UVM Verification Architecture

The verification environment is organized into reusable components following standard UVM methodology.

| Component | Function |
|-----------|----------|
| Sequence Item | Represents AXI4-Lite transactions |
| Sequencer | Coordinates transaction generation |
| Driver | Converts transactions into signal-level stimulus |
| Monitor | Observes interface activity and collects transactions |
| Master Agent | Provides master-side verification functionality |
| Slave Agent | Provides slave-side verification functionality |
| Command Agent | Drives the master command interface |
| Agent Configuration | Supports configurable agent operation |
| Reference Model | Generates expected transaction behavior |
| Scoreboard | Compares expected and observed results |
| Coverage Collector | Measures exercised functional scenarios |
| Assertions | Checks protocol-related signal behavior |
| Environment | Integrates verification components |
| Test | Configures and executes verification scenarios |

## Verification Methodology

The verification process includes:

1. RTL implementation of the AXI4-Lite Master and Slave.
2. Initial functional testing using SystemVerilog testbenches.
3. Development of transaction-level UVM components.
4. Integration of master, slave, and command agents.
5. Reference model and scoreboard-based functional checking.
6. Assertion-based protocol verification.
7. Functional coverage collection and analysis.

## Verification Scenarios

The verification environment targets the following functional scenarios:

- AXI4-Lite write transactions
- AXI4-Lite read transactions
- Read-after-write operations
- Address and data transfers
- VALID/READY handshake behavior
- Write and read response handling
- Master-side transaction verification
- Slave-side transaction verification
- Reset behavior
- Write strobe behavior

## Assertion-Based Verification

SystemVerilog Assertions (SVA) are incorporated into the verification environment to check protocol-related behavior.

Assertion-based verification complements scoreboard-based checking by monitoring signal-level behavior during simulation.

## Functional Coverage

Functional coverage is implemented using SystemVerilog coverage constructs to measure the functional scenarios exercised during simulation.

### Coverage Results

| Metric | Result |
|--------|--------|
| Functional Coverage | 100% |
| Verification Methodology | UVM |
| Functional Checking | Reference Model and Scoreboard |
| Protocol Checking | SystemVerilog Assertions |

The achieved 100% functional coverage corresponds to the implemented functional coverage model.

## Repository Structure

```text
AXI4-Lite-UVM-Verification/
│
├── rtl/
│   ├── axi_lite_slave.sv
│   └── axi_lite_master.sv
│
├── tb/
│   ├── interfaces/
│   │   ├── axi_lite_if.sv
│   │   └── axi_lite_cmd_if.sv
│   │
│   ├── transactions/
│   │   └── axi_lite_item.sv
│   │
│   ├── agents/
│   │   ├── axi_lite_agent_config.sv
│   │   ├── axi_lite_sequencer.sv
│   │   ├── axi_lite_driver.sv
│   │   ├── axi_lite_monitor.sv
│   │   ├── axi_lite_master_agent.sv
│   │   ├── axi_lite_slave_driver.sv
│   │   ├── axi_lite_slave_agent.sv
│   │   ├── axi_lite_cmd_driver.sv
│   │   └── axi_lite_cmd_agent.sv
│   │
│   ├── sequences/
│   │   ├── axi_lite_base_seq.sv
│   │   └── axi_lite_hw_seq.sv
│   │
│   ├── scoreboard/
│   │   ├── axi_lite_reference_model.sv
│   │   └── axi_lite_scoreboard.sv
│   │
│   ├── environment/
│   │   └── axi_lite_env.sv
│   │
│   ├── tests/
│   │   ├── axi_lite_base_test.sv
│   │   └── axi_lite_master_test.sv
│   │
│   ├── assertions/
│   │   └── axi_lite_assertions.sv
│   │
│   ├── coverage/
│   │   └── axi_lite_coverage.sv
│   │
│   ├── top/
│   │   ├── tb_axi_lite_slave.sv
│   │   ├── tb_axi_lite_master_slave.sv
│   │   ├── tb_uvm_slave.sv
│   │   └── tb_uvm_master.sv
│   │
│   └── axi_lite_pkg.sv
│   │
│   └── design.sv
│   └── testbench.sv
│    
├── results
└── README.md
```

## Tools and Technologies

| Tool / Technology | Application |
|-------------------|-------------|
| SystemVerilog | RTL Design and Verification |
| UVM | Functional Verification Methodology |
| SystemVerilog Assertions | Protocol Checking |
| Synopsys VCS | RTL and UVM Simulation |
| EDA Playground | Online Simulation Environment |
| EPWave | Waveform Analysis |
| GitHub | Source Code Management |

## Simulation Instructions

The project can be simulated using EDA Playground with a SystemVerilog and UVM-compatible simulator.

1. Open EDA Playground.
2. Select SystemVerilog as the design and testbench language.
3. Enable UVM support.
4. Select Synopsys VCS as the simulator.
5. Add the RTL and verification source files.
6. Configure the required include paths.
7. Select the appropriate testbench top module.

### Slave Verification

Top module:

`tb_uvm_slave`

### Master Verification

Top module:

`tb_uvm_master`

8. Run the simulation.
9. Analyze the UVM report, scoreboard results, assertion results, and functional coverage.

## Key Technical Highlights

- AXI4-Lite Master and Slave RTL implementation
- Modular and reusable UVM verification architecture
- Master, slave, and command-based verification agents
- Transaction-level stimulus generation
- Reference model-based functional verification
- Automated scoreboard-based checking
- Assertion-based protocol verification
- Functional coverage collection and analysis
- Achievement of 100% coverage for the implemented functional coverage model

## Future Enhancements

- Controlled RTL bug injection to evaluate verification effectiveness
- Extended constrained-random regression testing
- Additional protocol corner-case scenarios
- Extended functional and cross-coverage models
- RTL code coverage analysis
- Automated regression execution

## Learning Outcomes

This project demonstrates practical experience in:

- Digital RTL Design
- AMBA AXI4-Lite Protocol
- SystemVerilog
- Universal Verification Methodology
- Object-Oriented Programming in SystemVerilog
- Transaction-Level Verification
- Reference Model and Scoreboard Development
- Assertion-Based Verification
- Functional Coverage
- Simulation and Debugging
- Waveform Analysis
- SoC Interface Verification
