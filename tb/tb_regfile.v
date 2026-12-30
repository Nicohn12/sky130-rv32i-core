`timescale 1ns/1ps

module tb_regfile;
    reg         clk;
    reg         rst_n;
    reg         we;
    reg  [4:0]  rs1, rs2, rd;
    reg  [31:0] wdata;
    wire [31:0] rdata1, rdata2;

    integer errors = 0;

    regfile dut (
        .clk    (clk),
        .rst_n  (rst_n),
        .we     (we),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (wdata),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    // Reloj de 10 ns de período (100 MHz): cambia cada 5 ns
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task expect_reads;
        input [4:0]  in_rs1;
        input [4:0]  in_rs2;
        input [31:0] exp1;
        input [31:0] exp2;
        input [8*16-1:0] name;
        begin
            rs1 = in_rs1;
            rs2 = in_rs2;
            #1;
            if (rdata1 !== exp1 || rdata2 !== exp2) begin
                $display("FAIL [%0s]: r1=%h (exp %h) r2=%h (exp %h)",
                         name, rdata1, exp1, rdata2, exp2);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: x%0d=%h x%0d=%h", name, in_rs1, rdata1, in_rs2, rdata2);
            end
        end
    endtask

    initial begin
        $dumpfile("tb/regfile.vcd");
        $dumpvars(0, tb_regfile);

        // 1. Reset inicial
        rst_n = 1'b0;
        we    = 1'b0;
        rs1   = 5'd0; rs2 = 5'd0; rd = 5'd0; wdata = 32'd0;
        #12;
        rst_n = 1'b1;
        expect_reads(5'd1, 5'd2, 32'd0, 32'd0, "AFTER_RESET");

        // 2. Escribir x1 y x2 en flancos de reloj
        @(negedge clk); we = 1'b1; rd = 5'd1; wdata = 32'hDEAD_BEEF;
        @(posedge clk); #1;
        @(negedge clk); we = 1'b1; rd = 5'd2; wdata = 32'h1234_5678;
        @(posedge clk); #1;
        expect_reads(5'd1, 5'd2, 32'hDEAD_BEEF, 32'h1234_5678, "WRITE_X1_X2");

        // 3. Intentar sobrescribir x0 (debe seguir siendo 0)
        @(negedge clk); we = 1'b1; rd = 5'd0; wdata = 32'hFFFF_FFFF;
        @(posedge clk); #1;
        expect_reads(5'd0, 5'd1, 32'd0, 32'hDEAD_BEEF, "PROTECT_X0");

        // 4. Intentar escribir con we=0 (NO debe modificar x1)
        @(negedge clk); we = 1'b0; rd = 5'd1; wdata = 32'hAAAA_AAAA;
        @(posedge clk); #1;
        expect_reads(5'd1, 5'd2, 32'hDEAD_BEEF, 32'h1234_5678, "WE_DISABLED");

        // 5. Escribir el último registro x31
        @(negedge clk); we = 1'b1; rd = 5'd31; wdata = 32'hCAFE_BABE;
        @(posedge clk); #1;
        expect_reads(5'd31, 5'd0, 32'hCAFE_BABE, 32'd0, "WRITE_X31");

        if (errors == 0)
            $display("\n=== TODOS LOS TESTS DE REGFILE PASARON (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule
