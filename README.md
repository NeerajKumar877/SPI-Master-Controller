# SPI Master Controller Design and Verification

A parameterized **SPI Master Controller** implemented in Verilog HDL. The design supports 8-bit serial data transmission and reception using the SPI protocol in **Mode 0 (CPOL = 0, CPHA = 0)**.

The project includes RTL, a self-checking testbench, and simulation waveform generation using Icarus Verilog.

## 1. Project Overview

The SPI Master Controller manages serial communication with an SPI slave device.

It:
- Transmits 8-bit data serially through MOSI.
- Receives 8-bit data serially through MISO.
- Generates the serial clock (SCLK).
- Controls the slave using an active-low Chip Select signal.
- Uses an FSM to manage the transfer process.
- Generates a completion signal (`done`) after each transaction.

## 2. SPI Configuration

| Parameter | Configuration |
|---|---|
| Protocol | SPI |
| Controller | Master |
| Clock mode | Mode 0 |
| CPOL | 0 |
| CPHA | 0 |
| Data width | 8 bits |
| Bit order | MSB first |
| Clock divider | Parameterized (`CLK_DIV`, default 4) |
| Chip Select | Active low |

In SPI Mode 0, SCLK is idle low. Data is sampled on the rising edge and shifted on the falling edge.

## 3. Architecture

The design is organized around a finite state machine, transmit and receive shift registers, and clock/bit counters.

```mermaid
flowchart TD
    A["System Clock and Reset"] --> B["SPI Master Controller"]
    C["start and tx_data"] --> D["Control FSM"]
    B --> D

    D --> E["Clock Divider"]
    D --> F["Bit Counter"]
    D --> G["Transmit Shift Register"]
    D --> H["Receive Shift Register"]

    E --> I["SCLK"]
    G --> J["MOSI"]
    K["MISO"] --> H

    D --> L["Chip Select (cs_n)"]
    D --> M["busy and done"]
    H --> N["rx_data"]

    I -. "SPI Clock" .-> K
```

### Main blocks

**1. Control FSM**
- Controls the transaction sequence.
- Waits for a `start` request in the IDLE state.
- Enters the TRANSFER state to manage data transmission and reception.
- Returns to IDLE after all 8 bits are transferred.

**2. Clock Divider**
- Divides the system clock to generate the SPI serial clock.
- Uses the `CLK_DIV` parameter to control the clock rate.

**3. Transmit Shift Register**
- Loads the input `tx_data` when a transaction starts.
- Sends data serially through MOSI.
- Transmits the most significant bit first.

**4. Receive Shift Register**
- Samples incoming data from MISO.
- Shifts received bits into an 8-bit register.
- Transfers the completed byte to `rx_data`.

**5. Bit Counter**
- Tracks the number of bits transferred.
- Identifies when the complete 8-bit transaction has finished.

**6. Control and Status Signals**
- `cs_n`: Selects the SPI slave; active low.
- `busy`: Indicates an active transaction.
- `done`: Indicates transaction completion.

## 4. Signal Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | Input | System clock |
| `rst` | Input | Active-high asynchronous reset |
| `start` | Input | Starts an SPI transaction |
| `tx_data[7:0]` | Input | Data to transmit |
| `miso` | Input | Master In Slave Out |
| `mosi` | Output | Master Out Slave In |
| `sclk` | Output | SPI serial clock |
| `cs_n` | Output | Active-low slave select |
| `busy` | Output | Transfer in progress |
| `done` | Output | Transfer completion pulse |
| `rx_data[7:0]` | Output | Received data |

## 5. Project Structure

```text
SPI_Master_Controller/
│
├── rtl/
│   └── spi_master.v
│
├── tb/
│   └── tb_spi_master.v
│
├── README.md
├── .gitignore
└── spi_waveform.vcd   (generated during simulation)
```

## 6. Verification and Test Results

A Verilog testbench models an SPI slave and checks the master's transmitted and received data.

### Data transfer tests

| Test | Master TX | Master RX | Result |
|---|---|---|---|
| 1 | A5 | 3C | PASS |
| 2 | FF | 00 | PASS |
| 3 | 00 | FF | PASS |
| 4 | 55 | AA | PASS |
| 5 | 96 | 69 | PASS |

### Additional verification

- Tested a new `start` request while a transfer was already in progress.
- Checked `busy` and Chip Select status at transaction boundaries.
- Checked the `done` completion pulse.
- Tested asynchronous reset during an active transfer.
- Verified that the controller could complete another transaction after reset.

**Simulation result:** All five data-transfer tests and the active-reset test passed.

## 7. Tools Used

- Verilog HDL
- Icarus Verilog – RTL compilation and simulation
- GTKWave – waveform viewing
- Visual Studio Code – code editing

## 8. Running the Simulation

Install Icarus Verilog, then run these commands from the project directory:

### Compile

```bash
iverilog -Wall -o spi_sim rtl/spi_master.v tb/tb_spi_master.v
```

### Run simulation

```bash
vvp spi_sim
```

### View waveform

```bash
gtkwave spi_waveform.vcd
```

The testbench generates `spi_waveform.vcd`, which contains the signal transitions for waveform inspection.

## 9. Learning Outcomes

Through this project, the following digital-design concepts were implemented and explored:

- Finite State Machine (FSM) design
- Serial communication using the SPI protocol
- Clock division and edge-based data transfer
- Shift registers and counters
- Synchronous control logic and asynchronous reset
- RTL simulation and testbench-based verification

---

**Note:** This is an educational RTL design and simulation project. It has been simulated using Icarus Verilog; FPGA implementation and hardware validation have not been performed.
