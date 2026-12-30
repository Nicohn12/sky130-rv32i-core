// Generador de inmediatos / Sign-Extend para RISC-V (RV32I)

module imm_gen (
    input  wire [31:7] instr_imm, // Bits [31:7] de la instrucción (excluye opcode [6:0])
    input  wire [2:0]  imm_src,   // Formato elegido por control.v
    output reg  [31:0] imm_ext    // Inmediato extendido con signo a 32 bits
);

    localparam [2:0] IMM_I = 3'b000; // ADDI, LW, JALR, etc.
    localparam [2:0] IMM_S = 3'b001; // SW
    localparam [2:0] IMM_B = 3'b010; // BEQ, BNE, BLT, BGE...
    localparam [2:0] IMM_U = 3'b011; // LUI, AUIPC
    localparam [2:0] IMM_J = 3'b100; // JAL

    always @(*) begin
        case (imm_src)
            IMM_I:   imm_ext = {{20{instr_imm[31]}}, instr_imm[31:20]};
            IMM_S:   imm_ext = {{20{instr_imm[31]}}, instr_imm[31:25], instr_imm[11:7]};
            IMM_B:   imm_ext = {{20{instr_imm[31]}}, instr_imm[7], instr_imm[30:25], instr_imm[11:8], 1'b0};
            IMM_U:   imm_ext = {instr_imm[31:12], 12'd0};
            IMM_J:   imm_ext = {{12{instr_imm[31]}}, instr_imm[19:12], instr_imm[20], instr_imm[30:21], 1'b0};
            default: imm_ext = 32'd0;
        endcase
    end

endmodule
