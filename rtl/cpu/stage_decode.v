`default_nettype none


/// This generates the flags that the ALU is supposed to generate.
/// But in order to do branch resolution in d, we gotta make the flags here :(
module flag_logic(
        //flags
        output wire Z, //Output flags that the decode uses to resolve branches
        output wire V, //Output flags that the decode uses to resolve branches
        output wire N, //Output flags that the decode uses to resolve branches

        input wire [15:0] A, //what the alu is supposed to recieve
        input wire [15:0] B, //what the alu is supposed to recieve
        input wire [3:0] opcode,

        input wire clk,
        input wire rst_n
);

        //output of CLA used for finding Z V N flags of add and sub
        wire [15:0] cla_out;

        //output of shfter used for finding Z flags of the shifts
        wire [15:0] shft_out;

        //if cla overflowed. Used for V flag
        wire ovfl;

        //used to differentiate add and sub instructions
        wire sub;

        

        assign sub = opcode[0];

        CLA16 icla16(
                .A(A), 
                .B((sub) ? ~B : B), 
                .Cin(sub),	
                .Sum(cla_out), 
                .Cout()
        );

        assign ovfl = (sub) ? 
                        ((A[15] != B[15]) & (A[15] != cla_out[15])) 
                : 
                        ((A[15] == B[15]) & (A[15] != cla_out[15]));


        //shifter is needed for 
        Shifter i_shifter (
                .Shift_Out(shft_out),        
                .Shift_In(A),           
                .Shift_Val(B[3:0]),     
                .Mode(opcode[0])            
        );




        //Z is set by: ADD SUB XOR SLL SRA ROR
        //V is set by: ADD SUB
        //N is set by: ADD SUB
        reg Z_Enable;
        wire V_Enable;
        wire N_Enable;


        reg zraw;
        wire vraw;
        wire nraw;

        assign vraw = (opcode[3:1] == 3'b000) & (ovfl);

        assign nraw = (opcode[3:1] == 3'b000) & (cla_out[15]);


        //TODO verify this

        always @(*) begin
                case (opcode)
                        4'b0000, 4'b0001 : begin //add or sub
                                zraw = (cla_out == 16'h0000);
                                Z_Enable = 1'b1;
                        end

                        4'b0010 : begin //xor
                                zraw = ((A ^ B) == 16'h0000);
                                Z_Enable = 1'b1;
                        end

                        4'b0100, 4'b0101 : begin //shift
                                zraw = (shft_out == 16'h0000);
                                Z_Enable = 1'b1;
                        end

                        4'b0110 : begin
                                zraw = (A == 16'h0000);
                                Z_Enable = 1'b1;
                        end

                        default : begin
                                zraw = 16'h0000;
                                Z_Enable = 1'b0;
                        end

                endcase
        end
        
        assign V_Enable = ((opcode == 4'b0000) | (opcode == 4'b0001));
        assign N_Enable = ((opcode == 4'b0000) | (opcode == 4'b0001));

        wire zflop;
        wire vflop;
        wire nflop; 

        dff i_zflop(.q(zflop), .d(zraw),  .wen(Z_Enable), .clk(clk), .rst(~rst_n));      
        dff i_vflop(.q(vflop), .d(vraw),  .wen(V_Enable), .clk(clk), .rst(~rst_n));       
        dff i_nflop(.q(nflop), .d(nraw),  .wen(N_Enable), .clk(clk), .rst(~rst_n));

        //these flops also need to bypass
        assign Z = Z_Enable ? zraw : zflop; 
        assign V = V_Enable ? vraw : zflop; 
        assign N = N_Enable ? nraw : zflop; 
endmodule



module stage_decode(
        //outputs
        output wire [3:0] opcode,       //grabs the opcode from the instruction and gives it to alu
        output wire [15:0] ReadData1,   //data of register file read from register 1
        output wire [15:0] ReadData2,   //data of register file read from register 2
        output wire [15:0] extended_9b_imm,   //the 9 bit immediate that gets sign extended
        output wire [15:0] branch_address,
        
        output wire [3:0] d_rs,
        output wire [3:0] d_rt,
        output wire [3:0] d_rd,

        //control unit outputs
        output wire d_branch_rs, 
        output wire d_mem_write, 
        output wire d_mem_read, 
        output wire d_mem_to_reg, 
        output wire d_take_branch, 
        output wire d_hlt, 
        output wire d_alu_imm,
        output wire d_reg_write,
        output wire d_save_pc,
        output wire flush,

        //future stag input
        input wire w_reg_write,
        input wire w_save_pc,
        input wire [3:0] w_rd,

        //previous stage input
        input wire [15:0] data_back,    //data coming back from the writeback stage
        input wire [15:0] d_pc_plus2,     //takes in pc+2 from fetch for branch
        input wire [15:0] w_pc,     //takes in pc+2 from writeback for pcs
        input wire [15:0] instruction,  //instruction from the instruction memory

        input wire rst_n,
        input wire clk
        //forwarding unit outputs
);

        //these flags are generated by a unit in the decode stage so branches can be resolved in ID
        wire Z, V, N;

        wire lb_inst; 
        wire reg_dstn; // TODO: MIGHT BE IRRELEVANT

        //the rs rt rd of the instruction (rt changes depending on the instruction) 
        
        //split instruction to its components
        assign opcode = instruction[15:12]; //always
        assign d_rd = instruction[11:8];      
        assign d_rs = (lb_inst) ? instruction[11:8] : instruction[7:4];   
        assign d_rt = (opcode[3:1] == 3'b100) ? instruction[11:8] : instruction[3:0];  // if lw or sw grab rt from another position 

        // RegisterFile, SrcReg1: usually rs. rarely rd for llb or lhb instructions
        //               SrcReg2: rt always
        //               DstReg: rd or rarely rt only for lw
        //               WE: WriteEnable
        //               RE: 
        RegisterFile iREG (
                .clk(clk),
                .rst(~rst_n),
                .SrcReg1((lb_inst) ? d_rd : d_rs),    //put rd if LLB or LHB
                .SrcReg2(d_rt),                                   //always put rt here
                .DstReg(w_rd),           //THIS HAS BEEN CHANGED BEFORE
                .WriteReg(w_reg_write),
                .DstData((w_save_pc) ? w_pc : data_back),
                .SrcData1(ReadData1),
                .SrcData2(ReadData2)
        );


        
        // Control Unit
        controlunit iCONTROL1 (
                .opcode(opcode), 
                .rst_n(rst_n), 
                .branch_rs(d_branch_rs), 
                .mem_write(d_mem_write), 
                .mem_read(d_mem_read), 
                .mem_to_reg(d_mem_to_reg), 
                .take_branch(d_take_branch), 
                .hlt(d_hlt), 
                .reg_dstn(reg_dstn), // TODO: MIGHT BE IRRELEVANT
                .save_pc(d_save_pc), 
                .reg_write(d_reg_write), 
                .alu_imm(d_alu_imm), 
                .lb_inst(lb_inst),
                .flush(flush),
                .Z(Z),
                .V(V),
                .N(N),
                .ccc(instruction[11:9])
        );

        //take the lowest 9 bits and extend that to 16 bits
        assign extended_9b_imm = { {7{instruction[8]}}, instruction[8:0] };

        flag_logic iFlagLogic(
                .Z(Z),
                .V(V),
                .N(N),

                .A(ReadData1),
                .B(d_alu_imm ? extended_9b_imm : ReadData2),
                .opcode(opcode),
                
                .clk(clk),
                .rst_n(rst_n)
        );


        wire [15:0] branch_b;     //the calculated address that instruction B will take

        // PC + 9bimmediate<<1 = branch_b
        CLA16 iCLA2(.A(d_pc_plus2), .B(extended_9b_imm << 1), .Cin(1'b0), .Sum(branch_b), .Cout());

        assign branch_address = (d_branch_rs) ? ReadData1 : branch_b;

endmodule
