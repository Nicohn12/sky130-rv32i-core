`timescale 1ns/1ps

module tb_alu_regfile_top;
    reg         clk, rst_n, reg_we, alu_src;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] imm_ext;
    reg  [3:0]  alu_ctrl;
    wire [31:0] alu_result;
    wire        zero;

    integer errors = 0;

    alu_regfile_top dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .reg_we     (reg_we),
        .rs1        (rs1),
        .rs2        (rs2),
        .rd         (rd),
        .alu_src    (alu_src),
        .imm_ext    (imm_ext),
        .alu_ctrl   (alu_ctrl),
        .alu_result (alu_result),
        .zero       (zero)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task exec_op;
        input        in_we;
        input [4:0]  in_rs1, in_rs2, in_rd;
        input        in_alusrc;
        input [31:0] in_imm;
        input [3:0]  in_ctrl;
        input [31:0] exp_res;
        input        exp_zero;
        input [8*20-1:0] name;
        begin
            @(negedge clk);
            reg_we   = in_we;
            rs1      = in_rs1;
            rs2      = in_rs2;
            rd       = in_rd;
            alu_src  = in_alusrc;
            imm_ext  = in_imm;
            alu_ctrl = in_ctrl;
            #1; // Verificamos el resultado combinacional antes del flanco de subida
            if (alu_result !== exp_res || zero !== exp_zero) begin
                $display("FAIL [%0s]: res=%0d zero=%b (exp %0d / %b)",
                         name, alu_result, zero, exp_res, exp_zero);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: res=%0d zero=%b", name, alu_result, zero);
            end
            @(posedge clk); // Acá se guarda alu_result en regs[rd]
        end
    endtask

    initial begin
        $dumpfile("tb/alu_regfile_top.vcd");
        $dumpvars(0, tb_alu_regfile_top);

        rst_n = 1'b0; reg_we = 1'b0; alu_src = 1'b0;
        rs1 = 5'd0; rs2 = 5'd0; rd = 5'd0; imm_ext = 32'd0; alu_ctrl = 4'b0000;
        #12;
        rst_n = 1'b1;

        // 1) ADDI x1, x0, 10   -> x1 = 0 + 10 = 10
        exec_op(1'b1, 5'd0, 5'd0, 5'd1, 1'b1, 32'd10, 4'b0000, 32'd10, 1'b0, "ADDI_x1_10");
        // 2) ADDI x2, x0, 25   -> x2 = 0 + 25 = 25
        exec_op(1'b1, 5'd0, 5'd0, 5'd2, 1'b1, 32'd25, 4'b0000, 32'd25, 1'b0, "ADDI_x2_25");
        // 3) ADD  x3, x1, x2   -> x3 = 10 + 25 = 35
        exec_op(1'b1, 5'd1, 5'd2, 5'd3, 1'b0, 32'd0,  4'b0000, 32'd35, 1'b0, "ADD_x3_x1_x2");
        // 4) SUB  x4, x3, x1   -> x4 = 35 - 10 = 25
        exec_op(1'b1, 5'd3, 5'd1, 5'd4, 1'b0, 32'd0,  4'b0001, 32'd25, 1'b0, "SUB_x4_x3_x1");
        // 5) SUB  x5, x4, x2   -> x5 = 25 - 25 = 0 (zero = 1!)
        exec_op(1'b1, 5'd4, 5'd2, 5'd5, 1'b0, 32'd0,  4'b0001, 32'd0,  1'b1, "SUB_x5_ZERO");

        if (errors == 0)
            $display("\n=== DATAPATH FASE 1 OK (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule
