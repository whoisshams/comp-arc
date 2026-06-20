`default_nettype none

module hazard_detection_unit(
        output wire stall,

        input wire x_mem_read,
        input wire d_mem_write,
        input wire d_branch_rs,
        input wire d_take_branch,
        input wire [3:0] x_rd, //the reg that will be written to by mem load 
        inout wire [3:0] m_rd, //for branch stall use
        input wire [3:0] d_rs, //an operand of 
        input wire [3:0] d_rt,
        input wire [3:0] opcode,
        input wire rst_n        // Added reset signal
);
        wire load_stall; //stall that happens on a load to use
        wire branch_stall; //2 stalls that happen in order to resolve in branch

        //should stall on a load.
        //x_rd will always be what is written to on a mem read in this architecture
        //if thing in x needs to read memory and the thing in d needs the output of x, stall. Exception for sw in D stage
        assign load_stall = (~d_mem_write) & (x_mem_read) & ((x_rd == d_rs) | (x_rd == d_rt));

        // Control Hazard detection, predict not taken policy
        // This means whenever a branch is taken, there will be a control hazard
        //if rt or rs (things we use to resolve branch) have the correct value in the m or x stage, stall until the correct value comes here
        assign branch_stall = (opcode[3:1] == 3'b110) & ((d_rt == x_rd) | (d_rt == m_rd) | (d_rs == x_rd) | (d_rs == m_rd)) & (x_rd != 1'b0) & (m_rd != 1'b0);

        assign stall = (rst_n) ? (branch_stall | load_stall) : 1'b0;

endmodule