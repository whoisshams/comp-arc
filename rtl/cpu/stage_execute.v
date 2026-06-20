`default_nettype none

module stage_execute(
        output wire [15:0] ALUResult,  // result of the alu

        input wire [15:0] extended_9b_imm,
        input wire [3:0] opcode, 

        input wire [15:0] ReadData1,    //from reg file
        input wire [15:0] ReadData2,
        input wire [15:0] m_ALUResult,      // Forwarded input
        input wire [15:0] w_data_back,      // Result from writeback

        input wire [1:0] ForwardA, // mux control from forwarding unit
        input wire [1:0] ForwardB, // mux control from forwarding unit


        input wire alu_imm,             //control

        input wire rst_n,
        input wire clk

);
        wire [15:0] A;
        wire [15:0] B;        // inputs to the ALU    
        

        // Execute phase ALU, A and B are assigned and fed into the ALU. B is chosen based on if an immediate value is needed.
        // Updated to now choose forwarded data if needed
        assign A = (ForwardA == 2'b10) ? m_ALUResult :
           (ForwardA == 2'b01) ? w_data_back :
           ReadData1;

        //if instruction has alu_imm, it should use the immediate instead of the forwarded stuff
        assign B = alu_imm ? extended_9b_imm : (
                (ForwardB == 2'b10) ? m_ALUResult :
                ((ForwardB == 2'b01) ? w_data_back : ReadData2));

        //alu
        alu iALU (.A(A),.B(B),.Op(opcode), .Out(ALUResult));

        

        
endmodule