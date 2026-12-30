// Program Counter (PC) de 32 bits para RISC-V (RV32I)
module pc (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] pc_next, // Próxima dirección de instrucción
    output reg  [31:0] pc_curr  // Dirección actual (va a imem_addr)
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc_curr <= 32'd0;
        else
            pc_curr <= pc_next;
    end

endmodule
