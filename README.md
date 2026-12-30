# Core RISC-V RV32I Monociclo — Flujo RTL-to-GDSII en SkyWater 130 nm (`sky130A`)

Diseño digital ASIC de un procesador **RISC-V `RV32I` monociclo de 32 bits** escrito en Verilog sintetizable, verificado con un programa real en código máquina (sucesión de Fibonacci) y llevado hasta **GDSII verificado** sobre el PDK open-source **SkyWater 130 nm (`sky130A` / `sky130_fd_sc_hd`)** utilizando **IIC-OSIC-TOOLS** (Verilator, Icarus Verilog, LibreLane, Yosys, OpenROAD, OpenSTA, Magic, KLayout y Netgen).

---

## Arquitectura e ISA Soportada

Arquitectura **Harvard monociclo de 32 bits** con buses externos separados para memoria de instrucciones (`imem`) y memoria de datos (`dmem`), más un banco de **32 registros × 32 bits** con `x0` cableado a `0` (`992` flip-flops en `regfile` + `32` flip-flops en `pc` = **`1 024` flip-flops**).

| Módulo | Función |
| :--- | :--- |
| `rtl/alu.v` | ALU combinacional de 32 bits (`ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLT`, `SLTU`, `SLL`, `SRL`, `SRA`) y flag `zero` |
| `rtl/regfile.v` | Banco de registros 32×32 (2 lecturas combinacionales, 1 escritura síncrona, `x0 = 0`, reset asíncrono activo en bajo) |
| `rtl/pc.v` | *Program Counter* de 32 bits con reset asíncrono activo en bajo |
| `rtl/imm_gen.v` | Generador de inmediatos y extensión de signo para los 5 formatos (`I`, `S`, `B`, `U`, `J`) |
| `rtl/control.v` | Unidad de control combinacional (*Main Decoder*, *ALU Decoder* y lógica de saltos) |
| `rtl/rv32i_core.v` | Módulo *top* que integra los 5 bloques y expone los buses `imem` / `dmem` |
| `rtl/alu_regfile_top.v` | Sub-top intermedio de la Fase 1 (ALU + RegFile + MUX `ALUSrc`) |

**Subconjunto `RV32I` implementado:**
* **R-type:** `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLT`, `SLTU`, `SLL`, `SRL`, `SRA`
* **I-type ALU:** `ADDI`, `ANDI`, `ORI`, `XORI`, `SLTI`, `SLTIU`, `SLLI`, `SRLI`, `SRAI`
* **Memoria:** `LW`, `SW`
* **Branches:** `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
* **Saltos:** `JAL`, `JALR`
* **U-type:** `LUI`, `AUIPC`

---

## Verificación RTL (Verilator + Icarus Verilog)

* **Linting estricto (`verilator --lint-only -Wall`):** `0` warnings y `0` errores sobre todo el core (`rv32i_core`).
* **Testbenches unitarios *self-checking*:** `tb_alu.v`, `tb_regfile.v`, `tb_alu_regfile_top.v`, `tb_pc_imm.v` y `tb_control.v` (`0` errores en todos).
* **Test de integración (`tb/tb_rv32i_core.v`):** ejecuta un programa real en binario RISC-V que calcula los 10 primeros términos de **Fibonacci** (`1, 1, 2, 3, 5, 8, 13, 21, 34, 55`) guardándolos en RAM con `SW` dentro de un bucle `BNE`, relee `F[9] = 55` con `LW`, le suma `100` (`155`), lo escribe en `dmem[10]` y se detiene con `JAL x0, 0` (`0` errores).

---

## Implementación Física y Resultados PPA (`sky130_fd_sc_hd`)

![Layout físico ruteado de rv32i_core en SKY130A](results/rv32i_core_layout.jpg)

### 1. Signoff Físico

| Verificación | Herramienta | Resultado |
| :--- | :--- | :---: |
| **DRC** | Magic VLSI | `0` errores |
| **DRC** | KLayout | `0` errores |
| **Route DRC** | OpenROAD | `0` errores |
| **LVS** | Netgen | `0` errores (`Circuits match uniquely`) |
| **Antenna** | OpenROAD | `0` nets / `0` pines violados |
| **Hold Timing** | OpenSTA (9 corners) | `+0.152 ns` worst-case (`0` violaciones) |

### 2. Área, Ruteo y Potencia

| Métrica | Valor |
| :--- | :--- |
| **Dimensiones del die** | `515.77 µm × 526.49 µm` |
| **Área del die** | `271 548 µm²` (`0.272 mm²`) |
| **Área del core / Utilización** | `253 925 µm²` / **`48.6%`** |
| **Celdas estándar totales** | **`25 478`** |
| ↳ Flip-flops (`sequential_cell`) | `1 024` (`992` RegFile + `32` PC) |
| ↳ Compuertas combinacionales | `5 809` (+ `62` inversores) |
| ↳ Buffers de reloj (`clock_buffer`) | `130` |
| ↳ Diodos de antena (`antenna_cell`) | `11 586` |
| **Longitud total de cableado / Vías** | `820 309 µm` (~`82.0 cm`) / `112 834` vías |
| **Potencia total estimada** | **`3.96 mW`** (`2.14 mW` interna, `1.82 mW` conmutación, `0.15 µW` fuga) |

### 3. Timing STA Post-PnR Multi-Corner (`CLOCK_PERIOD = 45.0 ns`)

| Corner PVT | $V_{DD}$ | $T$ | Setup Slack | $T_{\min}$ | $f_{\max}$ |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **FF (Fast)** | `1.95 V` | `-40 °C` | `+16.30 ns` | `28.70 ns` | **`34.8 MHz`** |
| **TT (Típico)** | `1.80 V` | `25 °C` | `+10.67 ns` | `34.33 ns` | **`29.1 MHz`** |
| **SS (Slow)** | `1.60 V` | `100 °C` | `-5.07 ns` | `50.07 ns` | **`20.0 MHz`** |

> El diseño cierra setup limpio en `FF` y `TT` a `45.0 ns` (y cierra en los 9 corners, incluido `SS` a `100 °C / 1.60 V`, subiendo `CLOCK_PERIOD` a `50.0 ns`). Las métricas completas están en [`results/metrics.json`](results/metrics.json).

### Notas de Diseño Físico (`config.json`)
* **Mitigación de congestión en `met1`:** los dos multiplexores 32:1 del banco de registros generan alta densidad de vías en `met1`. Se ajustó `FP_CORE_UTIL: 25`, `PL_TARGET_DENSITY_PCT: 45` y *cell padding* (`GPL_CELL_PADDING: 4`, `DPL_CELL_PADDING: 2`) para garantizar `0` cortos y ruteo limpio.
* **Mitigación de antena:** se activaron `RUN_HEURISTIC_DIODE_INSERTION: true` y `DIODE_ON_PORTS: "in"` para insertar diodos antes del ruteo detallado, evitando re-iteraciones largas y cerrando con `0` violaciones de antena.

---

## Estructura del Repositorio

```text
sky130-rv32i-core/
├── .devcontainer/           # Configuración IIC-OSIC-TOOLS para GitHub Codespaces
├── rtl/                     # Módulos Verilog sintetizables (ALU, RegFile, PC, ImmGen, Control, Core)
├── tb/                      # Testbenches self-checking (unitarios + Fibonacci end-to-end)
├── results/                 # Entregables finales: GDSII, métricas JSON y captura del layout
├── config.json              # Receta de LibreLane (sky130A / sky130_fd_sc_hd)
├── start_gui.sh             # Script noVNC + Xtigervnc para Codespaces (puerto 6080)
├── .gitignore
└── README.md
```

---

## Reproducción

```bash
# 1. Lint estricto de todo el core
verilator --lint-only -Wall --top-module rv32i_core \
  rtl/alu.v rtl/regfile.v rtl/pc.v rtl/imm_gen.v rtl/control.v rtl/rv32i_core.v

# 2. Simulación end-to-end (Fibonacci en RV32I)
iverilog -o tb_rv32i.vvp \
  rtl/alu.v rtl/regfile.v rtl/pc.v rtl/imm_gen.v rtl/control.v rtl/rv32i_core.v \
  tb/tb_rv32i_core.v && vvp tb_rv32i.vvp

# 3. Flujo completo RTL-to-GDSII en SkyWater 130 nm
librelane --pdk sky130A --scl sky130_fd_sc_hd config.json

# 4. Inspección gráfica del GDSII (noVNC en puerto 6080)
./start_gui.sh
klayout -l /foss/pdks/sky130A/libs.tech/klayout/tech/sky130A.lyp results/rv32i_core.gds &
```
