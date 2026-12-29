`timescale 1ns/1ps

module tb_alu;
    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  alu_ctrl;
    wire [31:0] result;
    wire        zero;

    integer errors = 0;

    // Instancia del módulo bajo prueba (DUT = Device Under Test)
    alu dut (
        .a        (a),
        .b        (b),
        .alu_ctrl (alu_ctrl),
        .result   (result),
        .zero     (zero)
    );

    // Tarea auxiliar que aplica estímulos y verifica el resultado
    task check;
        input [31:0] in_a;
        input [31:0] in_b;
        input [3:0]  in_ctrl;
        input [31:0] exp_res;
        input        exp_zero;
        input [8*16-1:0] name;
        begin
            a = in_a;
            b = in_b;
            alu_ctrl = in_ctrl;
            #10; // Espera 10 ns para que se propaguen las señales
            if (result !== exp_res || zero !== exp_zero) begin
                $display("FAIL [%0s]: a=%h b=%h ctrl=%b -> got res=%h zero=%b (exp %h / %b)",
                         name, a, b, alu_ctrl, result, zero, exp_res, exp_zero);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: res=%h zero=%b", name, result, zero);
            end
        end
    endtask

    initial begin
        $dumpfile("tb/alu.vcd");
        $dumpvars(0, tb_alu);

        check(32'd15,        32'd10,        4'b0000, 32'd25,        1'b0, "ADD");
        check(32'd10,        32'd10,        4'b0001, 32'd0,         1'b1, "SUB_ZERO");
        check(32'hF0F0_00FF, 32'h0FF0_0F0F, 4'b0010, 32'h00F0_000F, 1'b0, "AND");
        check(32'hF000_000F, 32'h00FF_0000, 4'b0011, 32'hF0FF_000F, 1'b0, "OR");
        check(32'hAAAA_5555, 32'hFFFF_0000, 4'b0100, 32'h5555_5555, 1'b0, "XOR");

        // -1 (0xFFFFFFFF) < +1 -> con signo es 1, sin signo es 0
        check(32'hFFFF_FFFF, 32'd1,         4'b0101, 32'd1,         1'b0, "SLT_NEG");
        check(32'hFFFF_FFFF, 32'd1,         4'b0110, 32'd0,         1'b1, "SLTU_NEG");

        // Shifts (probando también que ignore bits superiores de b)
        check(32'h0000_0001, 32'd4,         4'b0111, 32'h0000_0010, 1'b0, "SLL");
        check(32'h8000_0000, 32'd4,         4'b1000, 32'h0800_0000, 1'b0, "SRL");
        check(32'h8000_0000, 32'd4,         4'b1001, 32'hF800_0000, 1'b0, "SRA_SIGN");

        if (errors == 0)
            $display("\n=== TODOS LOS TESTS PASARON (0 errores) ===");
        else
            $display("\n=== HUBO %0d ERRORES ===", errors);

        $finish;
    end
endmodule