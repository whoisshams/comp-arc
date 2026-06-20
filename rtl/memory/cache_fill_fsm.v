`default_nettype none

module cache_fill_FSM(
        input  wire clk,
        input  wire rst_n,
        input  wire miss_detected, // active high when tag match logic detects a miss
        input  wire [15:0] miss_address, // address that missed the cache
        input  wire [15:0] memory_data, // data returned by memory (after  delay)
        input  wire memory_data_valid, // active high indicates valid data returning on memory bus

        output wire  fsm_busy, // asserted while FSM is busy handling the miss (can be used as pipeline stall signal)
        output wire  write_data_array, // write enable to cache data array to signal when filling with memory_data
        output wire  write_tag_array, // write enable to cache tag array to signal when all words are filled in to data array
        output wire  [15:0] memory_address, // address to read from memory
        output wire  [2:0] word_cnt       //the word 0-7 in the block that is being fetched right now
);
/////////////////////////////////////////////////////////////////////////////////////////////\

        wire state;// 0 = idle    1 = wait
        wire nxt_state;

        
        //make a counter so 16 bytes can be fetched 2 bytes at a cycle
        wire [2:0] into_cnt;

        CLA3 cla3(
                .A(3'b0), 
                .B(word_cnt), 
                .Cin(1'b1),	
                .Sum(into_cnt), 
                .Cout()
        );

        dff data_cnt [2:0] (
                .q(word_cnt), 
                .d(into_cnt), 
                .wen(state & memory_data_valid), 
                .clk(clk), 
                .rst(~rst_n)
        );


        //state machine

        assign fsm_busy = state;
        assign nxt_state = (miss_detected & (~state)) | (state & (word_cnt != 3'b111));


        dff statemachine (
                .q(state), 
                .d(nxt_state), 
                .wen(1'b1), 
                .clk(clk), 
                .rst(~rst_n)
        );


        //write tag and valid bit
        //deassert stall
        assign write_tag_array = state & (~nxt_state);
        //done by fsm_busy = state


        //wait
        assign write_data_array = state;       


        //store memory address as the miss address so we keep writing to the right thing
        dff memory_address_flop [15:0] (
                .q(memory_address), 
                .d(miss_address), 
                .wen((~state) & nxt_state), 
                .clk(clk), 
                .rst(~rst_n)
        );


endmodule

