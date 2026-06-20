`default_nettype none

module forwarding_unit(
        output wire [1:0] ForwardA, // 2-bit control for ALU A input
        output wire [1:0] ForwardB, // 2-bit control for ALU B input
        output wire ForwardMem,     //used to forward wb to memory stage for sw

        input wire [3:0] x_rs, // Register rs in the execute phase
        input wire [3:0] x_rt, // Register rt in the execute phase
        input wire [3:0] m_rd, // Register rd in the memory phase
        input wire [3:0] w_rd, // Register rd in the writeback phase
        input wire w_reg_write, // Register Write control signal in writeback phase (Mem-Ex)
        input wire m_reg_write, // Register write control signal in memory phase (Ex-Ex)

        input wire [3:0] m_rt,        //for determining the operand register that sw will use as an address
        input wire m_mem_write  //for determining whether the instruction is sw 
);
        //ex to ex and ex to mem
        //if dst_reg == readdata1 or readdata2 forward to ex

        // First check for ex-ex forwarding (m_reg_write),
        // then check the write back rd and control signal
        assign ForwardA = (m_reg_write && (m_rd != 0) && (m_rd == x_rs)) ? 2'b10 : //10 = Ex-Ex
                  ((w_reg_write && (w_rd != 0) && (w_rd == x_rs)) ? 2'b01 : 2'b00); //01 = Mem-Ex

        assign ForwardB = (m_reg_write && (m_rd != 0) && (m_rd == x_rt)) ? 2'b10 : //10 = Ex-Ex
                  ((w_reg_write && (w_rd != 0) && (w_rd == x_rt)) ? 2'b01 : 2'b00); //01 = Mem-Ex

        //if mem_write, it is a store instruction. See if the thing in writeback is what we need here
        assign ForwardMem = m_mem_write & (w_rd == m_rt);
endmodule