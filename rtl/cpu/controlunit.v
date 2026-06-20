`default_nettype none

module controlunit (
        input wire [3:0] opcode,
        input wire rst_n, 
        input wire Z, 
        input wire N, 
        input wire V,
        input wire [2:0] ccc,

        output wire branch_rs, 
        output wire mem_write, 
        output wire mem_read, 
        output wire mem_to_reg, 
        output wire take_branch, 
        output wire hlt, 
        output wire reg_dstn, 
        output wire save_pc, 
        output reg reg_write, 
        output reg alu_imm, 
        output wire lb_inst,
        output wire flush
);
    
    reg branch_cond;
    always @(*) begin
        case (ccc)
            3'b000: branch_cond = ~Z;
            3'b001: branch_cond = Z;
            3'b010: branch_cond = ~(Z|N);
            3'b011: branch_cond = N;
            3'b100: branch_cond = (Z|~(Z|N));
            3'b101: branch_cond = (Z|N);
            3'b110: branch_cond = V;
            3'b111: branch_cond = 1'b1;
        endcase 
    end

    assign take_branch = branch_cond & (opcode[3:1] == 3'b110);

    //OPTIMIZE BELOW LATER MAYBE 

    //branch_rs only if opcode == br
    assign branch_rs = opcode == 4'b1101;

    assign flush = (take_branch);
    //memwrite only if opcode == store
    assign mem_write = opcode == 4'b1001;

    //memread only if lw
    assign mem_read = opcode == 4'b1000;
    assign mem_to_reg = opcode == 4'b1000;

    assign hlt = opcode == 4'b1111;

    assign reg_dstn = opcode == 4'b1000;

    assign save_pc = opcode == 4'b1110;

    always @(*) begin
        case (opcode)
            4'b1111, 4'b1101, 4'b1100, 4'b1001:
                reg_write = 1'b0; 
            default:
                reg_write = 1'b1;
        endcase 
    end

    always @(*) begin
        case (opcode)
            4'b0100, 4'b0101, 4'b0110, 4'b1000, 4'b1001, 4'b1010, 4'b1011, 4'b1100:
                alu_imm = 1'b1; 
            default:
                alu_imm = 1'b0;
        endcase 
    end

    assign lb_inst = opcode[3:1] == 3'b101;

endmodule