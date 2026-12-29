# Core RISC-V RV32I — Flujo RTL-to-GDSII en SkyWater 130 nm (`sky130A`)

Diseño digital ASIC de un procesador **RISC-V `RV32I` monociclo** en Verilog con flujo completo **RTL-to-GDSII** sobre el PDK open-source **SkyWater 130 nm (`sky130A` / `sky130_fd_sc_hd`)** usando **IIC-OSIC-TOOLS** (Verilator, Icarus Verilog, Yosys, OpenROAD, OpenSTA, Magic, Netgen, KLayout).

## Hoja de ruta

* **Fase 1:** ALU de 32 bits + Banco de Registros 32×32 (`x0 = 0`) verificados con testbenches *self-checking* y pasados hasta GDSII.
* **Fase 2:** Core `RV32I` monociclo completo (PC, decodificador/control, generador de inmediatos y buses externos `imem`/`dmem`), verificación con programas reales y análisis PPA (frecuencia máxima, área, potencia y *critical path* en STA).

## Estructura del proyecto

```text
sky130-rv32i-core/
├── .devcontainer/       # Configuración IIC-OSIC-TOOLS para GitHub Codespaces
├── rtl/                 # Módulos Verilog sintetizables
├── tb/                  # Testbenches self-checking y programas de prueba
├── start_gui.sh         # Escritorio gráfico noVNC (puerto 6080)
├── .gitignore
└── README.md
```

## Inicio rápido en GitHub Codespaces

1. Creá un Codespace en `main` (**Code → Codespaces → Create codespace on main**).
2. Verificá las herramientas disponibles en el entorno:
   ```bash
   which librelane openlane yosys openroad iverilog verilator klayout
   ```
3. Cuando necesites abrir herramientas gráficas (`klayout`, `gtkwave`, `openroad -gui`):
   ```bash
   ./start_gui.sh
   ```
   Luego abrí únicamente el puerto **`6080` (`noVNC Desktop`)** en la pestaña *Ports* → `vnc.html` → *Connect* (`DISPLAY=:1` ya viene preconfigurado).
