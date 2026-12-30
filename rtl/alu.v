// ALU combinacional de 32 bits para RISC-V (RV32I)


module alu (
    // Todo lo que entra o sale de la ALU
    input  wire [31:0] a,        // Entrada A (32 bits)
    input  wire [31:0] b,        // Entrada B (32 bits)
    input  wire [3:0]  alu_ctrl, // Le indica que operacion hacer (4 bits)
    output reg  [31:0] result,   // Resultado (32 bits)
    output wire        zero      // Vale 1 si result == 0
);

    //Diccionario de que operacion es cada codigo
    localparam [3:0] ALU_ADD  = 4'b0000;
    localparam [3:0] ALU_SUB  = 4'b0001;
    localparam [3:0] ALU_AND  = 4'b0010;
    localparam [3:0] ALU_OR   = 4'b0011;
    localparam [3:0] ALU_XOR  = 4'b0100;
    localparam [3:0] ALU_SLT  = 4'b0101; // Set Less Than (con signo)
    localparam [3:0] ALU_SLTU = 4'b0110; // Set Less Than Unsigned (sin signo)
    localparam [3:0] ALU_SLL  = 4'b0111; // Shift Left Logical
    localparam [3:0] ALU_SRL  = 4'b1000; // Shift Right Logical
    localparam [3:0] ALU_SRA  = 4'b1001; // Shift Right Arithmetic

    // Conecta el codigo anterior con la operacion que se va a realizar 
    always @(*) begin
        case (alu_ctrl)
            ALU_ADD:  result = a + b;
            ALU_SUB:  result = a - b;
            ALU_AND:  result = a & b;
            ALU_OR:   result = a | b;
            ALU_XOR:  result = a ^ b;
            ALU_SLT:  result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            ALU_SLTU: result = (a < b) ? 32'd1 : 32'd0;
            ALU_SLL:  result = a << b[4:0];
            ALU_SRL:  result = a >> b[4:0];
            ALU_SRA:  result = $unsigned($signed(a) >>> b[4:0]);
            default:  result = 32'd0; // Obligatorio para no inferir latches
        endcase
    end

    // Asignación continua (cable directo desde un comparador a cero)
    assign zero = (result == 32'd0);

endmodule
