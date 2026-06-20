`default_nettype none


module stage_memory(
        output wire [15:0] MemoryOutput, //output of the data memory
        output wire data_cache_stall,

        input wire mem_write, //control
        input wire mem_read,  //control
        input wire [15:0] ALUResult,   //result from ALU
        input wire [15:0] ReadData2,

        input wire rst_n,
        input wire clk

);

// LOOK AT RST, weird that one is rst_n and one is rst
cache memory(
    .address(ALUResult),
    .DataIn(ReadData2), 
    .cache_write(mem_write), 
    .cache_read(mem_read),
    .clk(clk), 
    .rst(rst_n), 

    .DataOut(MemoryOutput), //data read from the cache (data at address)
    .stall(data_cache_stall)
);

/*
        //memory 
        memory1c iMem (
                .data_out(MemoryOutput), 
                .data_in(ReadData2),    
                .addr(ALUResult),       //address calculated from ALU for lw or sw
                .enable(mem_read|mem_write), //this is correct. We only enable this when we read or write 
                .wr(mem_write), 
                .clk(clk), 
                .rst(~rst_n)
        );
*/
endmodule