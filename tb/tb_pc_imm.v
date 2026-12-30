`timescale 1ns/1ps

module tb_pc_imm;
    reg         clk, rst_n;
    reg  [31:0] pc_next;
    wire [31:0] pc_curr;

    reg  [31:0] instr;
    reg  [2:0]  imm_src;
    wire [31:0] imm_ext;

    integer errors = 0;

    pc u_pc (
        .clk     (clk),
        .rst_n   (rst_n),
        .pc_next (pc_next),
        .pc_curr (pc_curr)
    );

    imm_gen u_imm (
        .instr_imm (instr[31:7]),
        .imm_src   (imm_src),
        .imm_ext   (imm_ext)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_imm;
        input [31:0] in_instr;
        input [2:0]  in_src;
        input [31:0] exp_imm;
        input [8*16-1:0] name;
        begin
            instr   = in_instr;
            imm_src = in_src;
            #5;
            if (imm_ext !== exp_imm) begin
                $display("FAIL [%0s]: got %h (exp %h)", name, imm_ext, exp_imm);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: imm_ext=%h", name, imm_ext);
            end
        end
    endtask

    initial begin
        // --- Pruebas de PC ---
        rst_n = 1'b0; pc_next = 32'd0; instr = 32'd0; imm_src = 3'd0;
        #12;
        rst_n = 1'b1;
        if (pc_curr !== 32'd0) begin $display("FAIL [PC_RST]"); errors = errors + 1; end
        else $display("PASS [PC_RST]: pc=%h", pc_curr);

        @(negedge clk); pc_next = pc_curr + 32'd4;
        @(posedge clk); #1;
        if (pc_curr !== 32'd4) begin $display("FAIL [PC_4]"); errors = errors + 1; end
        else $display("PASS [PC_4]: pc=%h", pc_curr);

        @(negedge clk); pc_next = 32'h0000_0100;
        @(posedge clk); #1;
        if (pc_curr !== 32'h0000_0100) begin $display("FAIL [PC_JUMP]"); errors = errors + 1; end
        else $display("PASS [PC_JUMP]: pc=%h", pc_curr);

        // --- Pruebas de imm_gen con instrucciones RISC-V reales ---
        // ADDI x1, x0, -5   -> imm = -5 (0xFFFF_FFFB)
        check_imm(32'hFFB0_0093, 3'b000, 32'hFFFF_FFFB, "IMM_I_NEG5");
        // SW x2, -4(x1)     -> imm = -4 (0xFFFF_FFFC)
        check_imm(32'hFE20_AE23, 3'b001, 32'hFFFF_FFFC, "IMM_S_NEG4");
        // BEQ x1, x2, -8    -> imm = -8 (0xFFFF_FFF8)
        check_imm(32'hFE20_8CE3, 3'b010, 32'hFFFF_FFF8, "IMM_B_NEG8");
        // LUI x1, 0x12345   -> imm = 0x1234_5000
        check_imm(32'h1234_50B7, 3'b011, 32'h1234_5000, "IMM_U_LUI");
        // JAL x1, +16       -> imm = +16 (0x0000_0010)
        check_imm(32'h0100_00EF, 3'b100, 32'h0000_0010, "IMM_J_POS16");

        if (errors == 0)
            $display("\n=== PC + IMM_GEN OK (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule