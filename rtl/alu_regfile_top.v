// Fase 1: Datapath mínimo (Banco de Registros + MUX ALUSrc + ALU 32 bits)
module alu_regfile_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        reg_we,     // Habilita escritura en rd (WE3)
    input  wire [4:0]  rs1,        // Registro fuente 1 (A1)
    input  wire [4:0]  rs2,        // Registro fuente 2 (A2)
    input  wire [4:0]  rd,         // Registro destino (A3)
    input  wire        alu_src,    // 0 = usa rdata2, 1 = usa imm_ext
    input  wire [31:0] imm_ext,    // Inmediato extendido a 32 bits
    input  wire [3:0]  alu_ctrl,   // Operación de la ALU
    output wire [31:0] alu_result, // Resultado de la ALU (también vuelve a wdata)
    output wire        zero        // Flag zero de la ALU
);

    wire [31:0] rdata1;
    wire [31:0] rdata2;
    wire [31:0] alu_b;

    // Instancia del Banco de Registros
    regfile u_regfile (
        .clk    (clk),
        .rst_n  (rst_n),
        .we     (reg_we),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (alu_result), // El resultado de la ALU vuelve a guardarse en rd
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    // MUX ALUSrc: elige si la entrada B de la ALU viene de regfile o del inmediato
    assign alu_b = alu_src ? imm_ext : rdata2;

    // Instancia de la ALU
    alu u_alu (
        .a        (rdata1),
        .b        (alu_b),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        .zero     (zero)
    );

endmodule
