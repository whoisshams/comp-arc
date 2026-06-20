`default_nettype none

module stage_writeback(
        output wire [15:0] data_back, //data going back. From writeback stage
        
        input wire [15:0] MemoryOutput, //output of the data memory. It goes into writeback
        input wire mem_to_reg,
        input wire [15:0] ALUResult
);
        assign data_back = (mem_to_reg) ? MemoryOutput : ALUResult;
endmodule