`timescale 1ns/1ps

module tb_rv32i_core;
    reg         clk, rst_n;
    wire [31:0] imem_addr, dmem_addr, dmem_wdata;
    wire        dmem_we;
    wire [31:0] imem_rdata, dmem_rdata;

    // Memorias externas simuladas (64 palabras de 32 bits cada una)
    reg [31:0] imem [0:63];
    reg [31:0] dmem [0:63];
    integer i, errors;
    reg [31:0] expected_fib [0:9];

    rv32i_core dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .imem_addr  (imem_addr),
        .imem_rdata (imem_rdata),
        .dmem_addr  (dmem_addr),
        .dmem_wdata (dmem_wdata),
        .dmem_we    (dmem_we),
        .dmem_rdata (dmem_rdata)
    );

    // Lectura combinacional de IMEM y DMEM (dirección en bytes -> /4 = [7:2])
    assign imem_rdata = imem[imem_addr[7:2]];
    assign dmem_rdata = dmem[dmem_addr[7:2]];

    // Escritura síncrona en DMEM (SW)
    always @(posedge clk) begin
        if (dmem_we) begin
            dmem[dmem_addr[7:2]] <= dmem_wdata;
            $display("  [SW] dmem[%0d] (addr=%0d) <= %0d",
                     dmem_addr[7:2], dmem_addr, dmem_wdata);
        end
    end

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb/rv32i_core.vcd");
        $dumpvars(0, tb_rv32i_core);

        for (i = 0; i < 64; i = i + 1) begin
            imem[i] = 32'h0000_0013; // NOP (ADDI x0, x0, 0)
            dmem[i] = 32'd0;
        end

        // Programa RISC-V RV32I: calcula los 10 primeros números de Fibonacci en RAM,
        // relee F[9]=55 con LW, le suma 100 (=155) y lo guarda en dmem[10].
        imem[0]  = 32'h0010_0093; // 0x00: ADDI x1, x0, 1      (a = 1)
        imem[1]  = 32'h0010_0113; // 0x04: ADDI x2, x0, 1      (b = 1)
        imem[2]  = 32'h0000_0193; // 0x08: ADDI x3, x0, 0      (ptr = 0)
        imem[3]  = 32'h0280_0213; // 0x0C: ADDI x4, x0, 40     (fin = 10*4 bytes)
        // LOOP (0x10):
        imem[4]  = 32'h0011_A023; // 0x10: SW   x1, 0(x3)      (dmem[ptr/4] = a)
        imem[5]  = 32'h0020_82B3; // 0x14: ADD  x5, x1, x2     (next = a + b)
        imem[6]  = 32'h0001_0093; // 0x18: ADDI x1, x2, 0      (a = b)
        imem[7]  = 32'h0002_8113; // 0x1C: ADDI x2, x5, 0      (b = next)
        imem[8]  = 32'h0041_8193; // 0x20: ADDI x3, x3, 4      (ptr += 4)
        imem[9]  = 32'hFE41_96E3; // 0x24: BNE  x3, x4, -20    (si ptr != 40 -> 0x10)
        // POST-LOOP (0x28):
        imem[10] = 32'h0240_2303; // 0x28: LW   x6, 36(x0)     (x6 = dmem[9] = 55)
        imem[11] = 32'h0643_0393; // 0x2C: ADDI x7, x6, 100    (x7 = 55 + 100 = 155)
        imem[12] = 32'h0270_2423; // 0x30: SW   x7, 40(x0)     (dmem[10] = 155)
        imem[13] = 32'h0000_006F; // 0x34: JAL  x0, 0          (halt)

        expected_fib[0] = 32'd1;  expected_fib[1] = 32'd1;
        expected_fib[2] = 32'd2;  expected_fib[3] = 32'd3;
        expected_fib[4] = 32'd5;  expected_fib[5] = 32'd8;
        expected_fib[6] = 32'd13; expected_fib[7] = 32'd21;
        expected_fib[8] = 32'd34; expected_fib[9] = 32'd55;

        // Reset y ejecución de 80 ciclos de reloj
        rst_n = 1'b0;
        #12;
        rst_n = 1'b1;

        repeat (80) @(posedge clk);
        #1;

        errors = 0;
        for (i = 0; i < 10; i = i + 1) begin
            if (dmem[i] !== expected_fib[i]) begin
                $display("FAIL dmem[%0d] = %0d (exp %0d)", i, dmem[i], expected_fib[i]);
                errors = errors + 1;
            end
        end
        if (dmem[10] !== 32'd155) begin
            $display("FAIL LW+ADDI check: dmem[10] = %0d (exp 155)", dmem[10]);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("\n=== PROCESADOR RV32I OK: FIBONACCI (1..55) + LW/SW/BNE/JAL VERIFICADOS (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule