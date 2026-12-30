// Unidad de Control combinacional para RISC-V (RV32I monociclo)
module control (
    input  wire [6:0] opcode,     // instr[6:0]
    input  wire [2:0] funct3,     // instr[14:12]
    input  wire       funct7_5,   // instr[30] (distingue SUB de ADD y SRA de SRL)
    input  wire       zero,       // Flag zero desde alu.v
    output reg        reg_we,     // Escribir en regfile (WE3)
    output reg        dmem_we,    // Escribir en memoria de datos (SW)
    output reg        alu_src_a,  // 0 = rdata1, 1 = pc_curr (para AUIPC)
    output reg        alu_src_b,  // 0 = rdata2, 1 = imm_ext
    output reg  [1:0] result_src, // 00=ALU, 01=dmem(LW), 10=PC+4(JAL/JALR), 11=imm(LUI)
    output reg  [2:0] imm_src,    // Formato para imm_gen: I/S/B/U/J
    output reg  [3:0] alu_ctrl,   // Código de operación para alu.v
    output wire [1:0] pc_src      // 00=PC+4, 01=PC+imm, 10=JALR (alu_result)
);

    // Opcodes oficiales de RISC-V RV32I
    localparam [6:0] OP_R      = 7'b0110011; // ADD, SUB, AND, OR, XOR, SLT, SLTU, SLL, SRL, SRA
    localparam [6:0] OP_I_ALU  = 7'b0010011; // ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI
    localparam [6:0] OP_LOAD   = 7'b0000011; // LW
    localparam [6:0] OP_STORE  = 7'b0100011; // SW
    localparam [6:0] OP_BRANCH = 7'b1100011; // BEQ, BNE, BLT, BGE, BLTU, BGEU
    localparam [6:0] OP_JAL    = 7'b1101111; // JAL
    localparam [6:0] OP_JALR   = 7'b1100111; // JALR
    localparam [6:0] OP_LUI    = 7'b0110111; // LUI
    localparam [6:0] OP_AUIPC  = 7'b0010111; // AUIPC

    // Formatos de inmediato (iguales a imm_gen.v)
    localparam [2:0] IMM_I = 3'b000;
    localparam [2:0] IMM_S = 3'b001;
    localparam [2:0] IMM_B = 3'b010;
    localparam [2:0] IMM_U = 3'b011;
    localparam [2:0] IMM_J = 3'b100;

    // Códigos de ALU (iguales a alu.v)
    localparam [3:0] ALU_ADD  = 4'b0000;
    localparam [3:0] ALU_SUB  = 4'b0001;
    localparam [3:0] ALU_AND  = 4'b0010;
    localparam [3:0] ALU_OR   = 4'b0011;
    localparam [3:0] ALU_XOR  = 4'b0100;
    localparam [3:0] ALU_SLT  = 4'b0101;
    localparam [3:0] ALU_SLTU = 4'b0110;
    localparam [3:0] ALU_SLL  = 4'b0111;
    localparam [3:0] ALU_SRL  = 4'b1000;
    localparam [3:0] ALU_SRA  = 4'b1001;

    reg [1:0] alu_op;
    reg       branch;
    reg       jump;
    reg       jump_reg;
    reg       branch_taken;

    // 1. Main Decoder (depende solo de opcode)
    always @(*) begin
        // Valores por defecto (evitan latches si llega un opcode desconocido)
        reg_we     = 1'b0;
        dmem_we    = 1'b0;
        alu_src_a  = 1'b0;
        alu_src_b  = 1'b0;
        result_src = 2'b00;
        imm_src    = IMM_I;
        alu_op     = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        jump_reg   = 1'b0;

        case (opcode)
            OP_R: begin
                reg_we     = 1'b1;
                alu_op     = 2'b10;
            end
            OP_I_ALU: begin
                reg_we     = 1'b1;
                alu_src_b  = 1'b1;
                imm_src    = IMM_I;
                alu_op     = 2'b10;
            end
            OP_LOAD: begin
                reg_we     = 1'b1;
                alu_src_b  = 1'b1;
                imm_src    = IMM_I;
                result_src = 2'b01; // Dato de dmem_rdata
                alu_op     = 2'b00; // ADD (rs1 + imm)
            end
            OP_STORE: begin
                dmem_we    = 1'b1;
                alu_src_b  = 1'b1;
                imm_src    = IMM_S;
                alu_op     = 2'b00; // ADD (rs1 + imm)
            end
            OP_BRANCH: begin
                imm_src    = IMM_B;
                branch     = 1'b1;
                alu_op     = 2'b01; // Comparación de branch
            end
            OP_JAL: begin
                reg_we     = 1'b1;
                imm_src    = IMM_J;
                result_src = 2'b10; // Guarda PC+4 en rd
                jump       = 1'b1;
            end
            OP_JALR: begin
                reg_we     = 1'b1;
                alu_src_b  = 1'b1;
                imm_src    = IMM_I;
                result_src = 2'b10; // Guarda PC+4 en rd
                alu_op     = 2'b00; // ADD (rs1 + imm)
                jump_reg   = 1'b1;
            end
            OP_LUI: begin
                reg_we     = 1'b1;
                imm_src    = IMM_U;
                result_src = 2'b11; // Guarda imm_ext directo en rd
            end
            OP_AUIPC: begin
                reg_we     = 1'b1;
                alu_src_a  = 1'b1;  // Entrada A de ALU = pc_curr
                alu_src_b  = 1'b1;  // Entrada B de ALU = imm_ext
                imm_src    = IMM_U;
                alu_op     = 2'b00; // ADD (pc_curr + imm_ext)
            end
            default: begin
                // NOP / opcode inválido: todo apagado
            end
        endcase
    end

    // 2. ALU Decoder (traduce alu_op + funct3 + funct7_5 -> alu_ctrl)
    always @(*) begin
        alu_ctrl = ALU_ADD;
        case (alu_op)
            2'b00: alu_ctrl = ALU_ADD; // LW, SW, JALR, AUIPC
            2'b01: begin               // Branches
                case (funct3)
                    3'b000, 3'b001: alu_ctrl = ALU_SUB;  // BEQ, BNE
                    3'b100, 3'b101: alu_ctrl = ALU_SLT;  // BLT, BGE
                    3'b110, 3'b111: alu_ctrl = ALU_SLTU; // BLTU, BGEU
                    default:        alu_ctrl = ALU_SUB;
                endcase
            end
            2'b10: begin               // R-type e I-type ALU
                case (funct3)
                    // SUB existe solo en R-type (opcode[5]==1), nunca en ADDI (opcode[5]==0)
                    3'b000: alu_ctrl = (opcode[5] && funct7_5) ? ALU_SUB : ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                endcase
            end
            default: alu_ctrl = ALU_ADD;
        endcase
    end

    // 3. Evaluación de saltos condicionales y pc_src
    always @(*) begin
        case (funct3)
            3'b000:  branch_taken = zero;   // BEQ  (SUB == 0)
            3'b001:  branch_taken = !zero;  // BNE  (SUB != 0)
            3'b100:  branch_taken = !zero;  // BLT  (SLT == 1 -> zero == 0)
            3'b101:  branch_taken = zero;   // BGE  (SLT == 0 -> zero == 1)
            3'b110:  branch_taken = !zero;  // BLTU (SLTU == 1 -> zero == 0)
            3'b111:  branch_taken = zero;   // BGEU (SLTU == 0 -> zero == 1)
            default: branch_taken = 1'b0;
        endcase
    end

    assign pc_src = jump_reg                            ? 2'b10 :
                    (jump || (branch && branch_taken))  ? 2'b01 :
                                                          2'b00;

endmodule
