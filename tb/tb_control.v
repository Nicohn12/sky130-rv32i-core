`timescale 1ns/1ps

module tb_control;
    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg        funct7_5;
    reg        zero;

    wire       reg_we, dmem_we, alu_src_a, alu_src_b;
    wire [1:0] result_src, pc_src;
    wire [2:0] imm_src;
    wire [3:0] alu_ctrl;

    integer errors = 0;

    control dut (
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7_5   (funct7_5),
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

    task check_ctrl;
        input [6:0] in_op;
        input [2:0] in_f3;
        input       in_f7;
        input       in_z;
        input       exp_rwe, exp_mwe, exp_asb;
        input [1:0] exp_rsrc, exp_pcsrc;
        input [3:0] exp_aluctrl;
        input [8*16-1:0] name;
        begin
            opcode = in_op; funct3 = in_f3; funct7_5 = in_f7; zero = in_z;
            #5;
            if (reg_we !== exp_rwe || dmem_we !== exp_mwe || alu_src_b !== exp_asb ||
                result_src !== exp_rsrc || pc_src !== exp_pcsrc || alu_ctrl !== exp_aluctrl) begin
                $display("FAIL [%0s]: rwe=%b mwe=%b asb=%b rsrc=%b pcsrc=%b alu=%b",
                         name, reg_we, dmem_we, alu_src_b, result_src, pc_src, alu_ctrl);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: alu=%b pcsrc=%b rsrc=%b", name, alu_ctrl, pc_src, result_src);
            end
        end
    endtask

    initial begin
        // R-type ADD y SUB
        check_ctrl(7'b0110011, 3'b000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b00, 2'b00, 4'b0000, "ADD");
        check_ctrl(7'b0110011, 3'b000, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 2'b00, 2'b00, 4'b0001, "SUB");
        // ADDI negativo (funct7_5=1 NO debe volverlo SUB!)
        check_ctrl(7'b0010011, 3'b000, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 2'b00, 2'b00, 4'b0000, "ADDI_NEG");
        // SRAI (funct7_5=1 SÍ activa SRA)
        check_ctrl(7'b0010011, 3'b101, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 2'b00, 2'b00, 4'b1001, "SRAI");
        // LW y SW
        check_ctrl(7'b0000011, 3'b010, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 2'b01, 2'b00, 4'b0000, "LW");
        check_ctrl(7'b0100011, 3'b010, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 2'b00, 2'b00, 4'b0000, "SW");
        // BEQ tomado (zero=1) y no tomado (zero=0)
        check_ctrl(7'b1100011, 3'b000, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 2'b00, 2'b01, 4'b0001, "BEQ_TAKEN");
        check_ctrl(7'b1100011, 3'b000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, 2'b00, 4'b0001, "BEQ_NOT");
        // BNE tomado (zero=0)
        check_ctrl(7'b1100011, 3'b001, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, 2'b01, 4'b0001, "BNE_TAKEN");
        // JAL, JALR, LUI
        check_ctrl(7'b1101111, 3'b000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b10, 2'b01, 4'b0000, "JAL");
        check_ctrl(7'b1100111, 3'b000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 2'b10, 2'b10, 4'b0000, "JALR");
        check_ctrl(7'b0110111, 3'b000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b11, 2'b00, 4'b0000, "LUI");

        if (errors == 0)
            $display("\n=== CONTROL OK (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule