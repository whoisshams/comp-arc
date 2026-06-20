`default_nettype none

module stage_fetch(
        output wire [15:0] pc,
        output wire [15:0] pc_plus2,    //pc + 2
        output wire [15:0] instruction, //the instruction from memory 
        output wire instruction_cache_stall, //if we need to stall the pipeline because of an instruction miss

        input wire take_branch,         //control flag
        input wire [15:0] branch_address, //the address to branch to if we do branch

        input wire pc_write,            //write enable for the pc
        input wire rst_n,
        input wire clk
);

        wire [15:0] into_pc; //what goes into the pc register
        wire f_halt; // Internal signal that detects when a halt is fetched.
        //2 muxes that go into the pc register, halt is handled in fetch stage.
        assign f_halt = (take_branch) ? 1'b0 : (instruction[15] & instruction[14] & instruction[13] & instruction[12]);
        assign into_pc = (~rst_n) ? (16'h0000) : ((f_halt) ?  (pc) : ((take_branch) ? branch_address : pc_plus2));
        
        //holds pc
        dff i_pcReg [15:0] (.q(pc), .d(into_pc), .wen(pc_write), .rst(~rst_n), .clk(clk)); 

        // PC+2 Adder
        CLA16 iCLA1(.A(pc), .B(16'h0002), .Cin(1'b0), .Sum(pc_plus2), .Cout());


        //instruction memory hierarchy
        cache instructMem(
                .address(pc),
                .DataIn(16'h0000),
                .cache_write(1'b0),
                .cache_read(1'b1),
                .clk(clk),
                .rst(~rst_n),

                .DataOut(instruction),
                .stall(instruction_cache_stall)
        );
endmodule