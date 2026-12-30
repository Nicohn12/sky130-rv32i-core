// Core RISC-V RV32I monociclo completo (32 bits)
// Integra: pc + control + imm_gen + regfile + alu
// Expone buses externos para Instruction Memory (imem) y Data Memory (dmem)
module rv32i_core (
    input  wire        clk,
    input  wire        rst_n,

    // Bus de Memoria de Instrucciones (IMEM)
    output wire [31:0] imem_addr,   // Dirección de instrucción (PC)
    input  wire [31:0] imem_rdata,  // Instrucción de 32 bits leída

    // Bus de Memoria de Datos (DMEM)
    output wire [31:0] dmem_addr,   // Dirección de RAM (sale de alu_result)
    output wire [31:0] dmem_wdata,  // Dato a escribir en SW (sale de rdata2)
    output wire        dmem_we,     // Write Enable de RAM (1 en SW)
    input  wire [31:0] dmem_rdata   // Dato leído de RAM en LW
);

    // Cables internos del datapath
    wire [31:0] pc_curr, pc_plus4, pc_target;
    reg  [31:0] pc_next;

    wire        reg_we, alu_src_a, alu_src_b, zero;
    wire [1:0]  result_src, pc_src;
    wire [2:0]  imm_src;
    wire [3:0]  alu_ctrl;

    wire [31:0] imm_ext;
    wire [31:0] rdata1, rdata2;
    wire [31:0] alu_a, alu_b, alu_result;
    reg  [31:0] wb_data;

    // 1. Program Counter + sumadores de PC
    pc u_pc (
        .clk     (clk),
        .rst_n   (rst_n),
        .pc_next (pc_next),
        .pc_curr (pc_curr)
    );

    assign imem_addr = pc_curr;
    assign pc_plus4  = pc_curr + 32'd4;
    assign pc_target = pc_curr + imm_ext;

    // MUX PCSrc: elige próximo PC (PC+4, PC+imm o JALR)
    always @(*) begin
        case (pc_src)
            2'b00:   pc_next = pc_plus4;
            2'b01:   pc_next = pc_target;
            2'b10:   pc_next = {alu_result[31:1], 1'b0}; // JALR (bit 0 = 0)
            default: pc_next = pc_plus4;
        endcase
    end

    // 2. Unidad de Control
    control u_control (
        .opcode     (imem_rdata[6:0]),
        .funct3     (imem_rdata[14:12]),
        .funct7_5   (imem_rdata[30]),
        .zero       (zero),
        .reg_we     (reg_we),
        .dmem_we    (dmem_we),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .result_src (result_src),
        .imm_src    (imm_src),
        .alu_ctrl   (alu_ctrl),
        .pc_src     (pc_src)
    );

    // 3. Generador de inmediatos (Sign-Extend)
    imm_gen u_imm_gen (
        .instr_imm (imem_rdata[31:7]),
        .imm_src   (imm_src),
        .imm_ext   (imm_ext)
    );

    // 4. Banco de Registros (32x32)
    regfile u_regfile (
        .clk    (clk),
        .rst_n  (rst_n),
        .we     (reg_we),
        .rs1    (imem_rdata[19:15]),
        .rs2    (imem_rdata[24:20]),
        .rd     (imem_rdata[11:7]),
        .wdata  (wb_data),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    // 5. MUXes de entrada + ALU 32 bits
    assign alu_a = alu_src_a ? pc_curr : rdata1;
    assign alu_b = alu_src_b ? imm_ext : rdata2;

    alu u_alu (
        .a        (alu_a),
        .b        (alu_b),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        .zero     (zero)
    );

    // 6. Bus de memoria de datos + MUX de Write-Back (vuelta a regfile)
    assign dmem_addr  = alu_result;
    assign dmem_wdata = rdata2;

    always @(*) begin
        case (result_src)
            2'b00: wb_data = alu_result;
            2'b01: wb_data = dmem_rdata; // LW
            2'b10: wb_data = pc_plus4;   // JAL / JALR
            2'b11: wb_data = imm_ext;    // LUI
        endcase
    end

endmodule
