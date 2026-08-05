# Cache Controller Functional Coverage & Verification

A SystemVerilog RTL design and functional verification environment for a 4-depth direct-mapped cache controller. This project demonstrates state machine verification, transition coverage, cross coverage, and coverage reporting using Synopsys VCS on EDA Playground.

---

## Key Features & Architecture

### **Design Features**
* **4-Depth Cache Memory:** Manages cache lines containing tag, data payload, and dirty bits.
* **5-State FSM Controller:** Handles cache state transitions:
  * `IDLE`: Waits for incoming CPU requests.
  * `LOOKUP`: Evaluates tag matches to determine HIT or MISS.
  * `HIT`: Processes direct read data output or updates dirty cache lines.
  * `MISS`: Identifies unmapped or modified cache entries.
  * `LINE_FILL`: Fetches and updates entries in cache memory.

### **Verification & Coverage Techniques**
* **FSM Transition Bins:** Full sequence coverage tracking state progressions (`IDLE => LOOKUP => HIT`, `HIT => LINE_FILL`, etc.).
* **Cross Coverage:** Analyzes concurrent signal states (e.g., crossing `write` and `read` enables).
* **Bin Controls:** Utilizes `illegal_bins` and `ignore_bins` to identify and filter invalid signal combinations.
* **Instance Coverage:** Tracks per-instance functional metrics (`option.per_instance = 1`) reporting runtime percentages via `get_inst_coverage()`.

EDA Playground: https://www.edaplayground.com/x/Rtd4
---
