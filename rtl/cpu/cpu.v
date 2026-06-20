`default_nettype none


//TO-DO
// Implement a global memory stall, done but needs to be verified.
// Instruction fetch stall, done already
// Cache Hits/Misses - easy after review
// Cache Miss Handler - easy after review
// Implement Write Through and Write Allocate policy - easy after review
// implement LRU replacement policy - needs most work

module cpu(input wire clk, input wire rst_n, output wire [15:0] pc, output wire hlt);


        wire stall; //stalls the decode stage only when there is a load to use 
        wire instruction_cache_stall; //used to stall when cache misses in insruction memory
        wire data_cache_stall;
        wire flush;
        wire no_op;
        assign no_op = 16'h0000;

//signals have a processor stage prefix.

//TODO: I think I should make prefix upper or lower case indicating if it is
// an intermediate signal or an output of a flop

        //flopped signals


        //signals that go back in the pipeline will be stated above.
        wire [15:0] w_MemoryOutput;
        wire [15:0] d_branch_address;

        wire w_reg_write;
        wire w_save_pc;
        wire w_hlt;
        wire [15:0] w_data_back;
        wire [3:0] w_rd;
        wire [15:0] w_pc;

        wire d_take_branch;


        assign hlt = w_hlt;
        
////////////////////////////////////////////////////////////////////////////////////////////////////////////
////FETCH STAGE/////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////

        wire [15:0] f_pc_plus2;    //pc + 2
        wire [15:0] f_instruction; //the instruction from memory 

        wire [15:0] d_pc_plus2;
        wire [15:0] d_instruction;
        wire [15:0] d_pc;

        stage_fetch ifetch( 
                //outputs
                .pc(pc),
                .pc_plus2(f_pc_plus2),    
                .instruction(f_instruction),   
                .instruction_cache_stall(instruction_cache_stall),

                //inputs
                .take_branch(d_take_branch), 
                .branch_address(d_branch_address),

                .pc_write((~stall) & (~instruction_cache_stall)),
                .rst_n(rst_n),
                .clk(clk)
        );


        //f->d flops can be flushed
        dff IF_ID1 [15:0] (.q(d_pc_plus2),    .d(flush ? 16'h0000 : f_pc_plus2),    .wen(~(stall) & (~instruction_cache_stall) & (~data_cache_stall)), .rst((~rst_n)), .clk(clk));
        dff IF_ID2 [15:0] (.q(d_instruction), .d(flush ? 16'h0000 : f_instruction), .wen(~(stall) & (~instruction_cache_stall) & (~data_cache_stall)), .rst((~rst_n)), .clk(clk));
        dff IF_ID3 [15:0] (.q(d_pc),          .d(flush ? 16'h0000 : pc),            .wen(~(stall) & (~instruction_cache_stall) & (~data_cache_stall)), .rst((~rst_n)), .clk(clk));


////////////////////////////////////////////////////////////////////////////////////////////////////////////
////DECODE STAGE////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////


        wire [3:0]  d_opcode;
        wire [15:0] d_ReadData1;
        wire [15:0] d_ReadData2;
        wire [15:0] d_extended_9b_imm;
        wire [15:0] actual_instruction; // This is just used for flushes. If flush = 16'h0000, else, d_instruction
        wire d_branch_rs;
        wire d_mem_write;
        wire d_mem_read;
        wire d_mem_to_reg;
        wire d_hlt;
        wire d_alu_imm;
        wire d_reg_write;
        wire d_save_pc;

        wire [3:0] d_rs;
        wire [3:0] d_rt;
        wire [3:0] d_rd;



        //outputs of this stage
        wire [3:0]  x_opcode;
        wire [15:0] x_ReadData1;
        wire [15:0] x_ReadData2;
        wire [15:0] x_extended_9b_imm;

        wire x_mem_write;
        wire x_mem_read;
        wire x_mem_to_reg;
        wire x_hlt;
        wire x_alu_imm;
        wire x_reg_write;
        wire x_save_pc;

        wire [3:0] x_rs;
        wire [3:0] x_rt;
        wire [3:0] x_rd;
        
        wire [15:0] x_pc; //used only for pcs
       
        stage_decode idecode(
                //outputs
                .opcode(d_opcode),       //grabs the opcode from the instruction and gives it to everyone
                .ReadData1(d_ReadData1),   //data of register file read from register 1
                .ReadData2(d_ReadData2),   //data of register file read from register 2
                .extended_9b_imm(d_extended_9b_imm),   //the 9 bit immediate that gets sign extended
                .branch_address(d_branch_address),    //the calculated branch address to take on BR
                //rs rd rt going out
                .d_rs(d_rs),
                .d_rt(d_rt),
                .d_rd(d_rd),

                //more outputs
                .d_branch_rs(d_branch_rs),
                .d_mem_write(d_mem_write),
                .d_mem_read(d_mem_read),
                .d_mem_to_reg(d_mem_to_reg),
                .d_take_branch(d_take_branch),
                .d_hlt(d_hlt),
                .d_alu_imm(d_alu_imm),
                .d_reg_write(d_reg_write),
                .d_save_pc(d_save_pc),

                .w_reg_write(w_reg_write),
                .w_save_pc(w_save_pc),
                .flush(flush),
                

                //inputs
                .data_back(w_data_back),
                .d_pc_plus2(d_pc_plus2),     //takes in pc+2
                .w_pc(w_pc),
                .instruction(d_instruction),  //instruction from the instruction memory or flush (no_op)
                .w_rd(w_rd),

                .rst_n(rst_n),
                .clk(clk)
        );

        // TODO: should we really clear the whole register for a stall or just the flags?
        dff ID_EX1 [3:0]  (.q(x_opcode),          .d(d_opcode),          .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX2 [15:0] (.q(x_ReadData1),       .d(d_ReadData1      ), .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX3 [15:0] (.q(x_ReadData2),       .d(d_ReadData2      ), .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX4 [15:0] (.q(x_extended_9b_imm), .d(d_extended_9b_imm), .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
          
        dff ID_EX6        (.q(x_mem_write),      .d(d_mem_write ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX7        (.q(x_mem_read),       .d(d_mem_read  ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX8        (.q(x_mem_to_reg),     .d(d_mem_to_reg),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX10       (.q(x_hlt),            .d(d_hlt       ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX11       (.q(x_alu_imm),        .d(d_alu_imm   ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX12       (.q(x_reg_write),      .d(d_reg_write ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX17       (.q(x_save_pc),        .d(d_save_pc   ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff ID_EX13 [3:0] (.q(x_rs),             .d((d_rs)),             .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX14 [3:0] (.q(x_rt),             .d((d_rt)),             .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff ID_EX15 [3:0] (.q(x_rd),             .d((d_rd)),             .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff ID_EX16 [15:0] (.q(x_pc),    .d(d_pc),                       .wen(~data_cache_stall), .rst((~rst_n)), .clk(clk));


////////////////////////////////////////////////////////////////////////////////////////////////////////////
////EXECUTE STAGE///////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////

//DO NOT FLOP FLAGS THEY ARE ALREADY FLOPPED

        wire [15:0] x_ALUResult;

        wire [15:0] m_ALUResult;
        wire [15:0] m_ReadData2;
        

        //propogated signals
        wire m_mem_write;
        wire m_mem_read;
        wire m_mem_to_reg;
        wire m_hlt;
        wire m_reg_write;
        wire m_save_pc;
        

        wire [3:0] m_rs;
        wire [3:0] m_rt;
        wire [3:0] m_rd;

        wire [15:0] m_pc;

        wire [1:0] ForwardA, ForwardB;
        wire ForwardMem;

        stage_execute iexe(
                //outputs
                .ALUResult(x_ALUResult),  // result of the alu

                //inputs
                .extended_9b_imm(x_extended_9b_imm),
                .opcode(x_opcode),    
                .ReadData1(x_ReadData1),
                .ReadData2(x_ReadData2),  
                .m_ALUResult(m_ALUResult), // forwarding
                .w_data_back(w_data_back), // forwarding
                .ForwardA(ForwardA),       // forwarding   
                .ForwardB(ForwardB),       // forwarding     
                .alu_imm(x_alu_imm),       // control

                .rst_n(rst_n),
                .clk(clk)
        );

        // Forward Unit instantiation MAY REQUIRE CHANGES WHERE WIRES ARE DECLARED
        forwarding_unit iforward(
                .ForwardA(ForwardA),
                .ForwardB(ForwardB),
                .ForwardMem(ForwardMem),

                .x_rs(x_rs),
                .x_rt(x_rt),
                .m_rd(m_rd),
                .w_rd(w_rd),
                .w_reg_write(w_reg_write), 
                .m_reg_write(m_reg_write),
                
                .m_rt(m_rt),
                .m_mem_write(m_mem_write)
        );



        dff EX_MEM2 [15:0] (.q(m_ALUResult),       .d(x_ALUResult),      .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM3 [15:0] (.q(m_ReadData2),       .d(x_ReadData2),      .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        
        dff EX_MEM4 (.q(m_mem_to_reg),      .d(x_mem_to_reg),            .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM5 (.q(m_save_pc),         .d(x_save_pc),               .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM6 (.q(m_reg_write),       .d(x_reg_write),             .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff EX_MEM7 [3:0] (.q(m_rs),              .d(x_rs),              .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM8 [3:0] (.q(m_rt),              .d(x_rt),              .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM9 [3:0] (.q(m_rd),              .d(x_rd),              .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        
        //propogated control signals
        dff EX_MEM10(.q(m_mem_write    ),     .d(x_mem_write    ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM12(.q(m_mem_read     ),     .d(x_mem_read     ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff EX_MEM15(.q(m_hlt          ),     .d(x_hlt          ),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff EX_MEM16 [15:0] (.q(m_pc),    .d(x_pc),                      .wen(~data_cache_stall), .rst((~rst_n)), .clk(clk));


////////////////////////////////////////////////////////////////////////////////////////////////////////////
///Memory Stage/////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////

        wire [15:0] m_MemoryOutput;
        wire [15:0] w_ALUResult;
        wire w_mem_to_reg;
        

        stage_memory imem(
                //output
                .MemoryOutput(m_MemoryOutput), //output of the data memory
                .data_cache_stall(data_cache_stall),

                //input
                .mem_write(m_mem_write), //control - used in memory phase
                .mem_read(m_mem_read),  //control - used in memory phase
                .ALUResult(m_ALUResult),   //result from ALU
                .ReadData2((ForwardMem) ? w_data_back : m_ReadData2),

                .rst_n(rst_n),
                .clk(clk)
        );




        // Propogated Control Signals
        dff MEM_WB1 (.q(w_mem_to_reg),       .d(m_mem_to_reg),      .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff MEM_WB3 (.q(w_hlt),              .d(m_hlt),             .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff MEM_WB4 (.q(w_reg_write),        .d(m_reg_write),       .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));
        dff MEM_WB5 (.q(w_save_pc),          .d(m_save_pc),         .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff MEM_WB6 [15:0] (.q(w_MemoryOutput), .d(m_MemoryOutput), .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff MEM_WB9 [3:0]  (.q(w_rd),           .d(m_rd),           .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff MEM_WB7 [15:0] (.q(w_ALUResult),  .d(m_ALUResult),      .wen(~data_cache_stall), .rst(~rst_n), .clk(clk));

        dff MEM_WB8 [15:0] (.q(w_pc),    .d(m_pc),                  .wen(~data_cache_stall), .rst((~rst_n)), .clk(clk));
        

////////////////////////////////////////////////////////////////////////////////////////////////////////////
////Write Back Stage////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////

// no flopping here

        stage_writeback iwriteback(
                .data_back(w_data_back),    //data going back. From writeback stage

                .MemoryOutput(w_MemoryOutput), //output of the data memory. It goes into writeback
                .mem_to_reg(w_mem_to_reg),
                .ALUResult(w_ALUResult)            
        );
        

////////////////////////////////////////////////////////////////////////////////////////////////////////////
////misc control units//////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////////////
        
        hazard_detection_unit hazard_detect(
                .stall(stall),

                .d_branch_rs(d_branch_rs),
                .d_take_branch(d_take_branch),
                .x_mem_read(x_mem_read),
                .d_mem_write(d_mem_write),
                .x_rd(x_rd), //the reg that will be written to by mem load 
                .m_rd(m_rd),
                .d_rs(d_rs), //an operand of 
                .d_rt(d_rt),
                .opcode(d_opcode),

                .rst_n(rst_n)
        );

endmodule