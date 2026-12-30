// Banco de registros 32x32 bits para RISC-V (RV32I)
module regfile (
    input  wire        clk,    // Reloj del sistema
    input  wire        rst_n,  // Reset asíncrono activo en bajo (0 = reset)
    input  wire        we,     // Write Enable (1 = escribir en rd)
    input  wire [4:0]  rs1,    // Dirección de entrada 1 
    input  wire [4:0]  rs2,    // Dirección de entrada 2
    input  wire [4:0]  rd,     // Dirección de guardado 
    input  wire [31:0] wdata,  // Dato a escribir que sale de la ALU
    output wire [31:0] rdata1, // Dato salida 1
    output wire [31:0] rdata2  // Dato salida 2
);

    // 32 registros de 32 bits cada uno
    reg [31:0] regs [0:31];
    integer i;

    // Bloque secuencial: se dispara en flanco ascendente de clk o bajada de rst_n
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin // Si el rst_n = 0, se ponen todos los registros en 0
            for (i = 0; i < 32; i = i + 1) begin
                regs[i] <= 32'd0;
            end
        end else if (we && (rd != 5'd0)) begin // En cambio si rst_n = 1 y el clk subio, se guarda wdata en la direccion rd, solamente si se activa el WE
            regs[rd] <= wdata;
        end
    end

    // Lectura combinacional con protección explícita para x0 = 0
    assign rdata1 = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
    assign rdata2 = (rs2 == 5'd0) ? 32'd0 : regs[rs2];

endmodule
