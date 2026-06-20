

`default_nettype none

//abstraction of the memory hierarchy. It seems like a cache but also includes main memory
module cache(
    input wire [15:0] address,
    input wire [15:0] DataIn, 
    input wire cache_write,     //if we store stuff in memory do wen
    input wire cache_read,     //if we read
    input wire clk, 
    input wire rst, 

    output wire [15:0] DataOut, //data read from the cache (data at address)
    output wire stall
);

    //split memory address into these 3
    wire [5:0] tag;
    wire [5:0] index;   
    wire [3:0] offset;


    wire [15:0] data_array_out_way0;
    wire [15:0] data_array_out_way1;
    wire [7:0] meta_data_out_way0;
    wire [7:0] meta_data_out_way1;


    // Miss or hit logic. Used by fsm
    wire miss_detected;

    //outputs of fsm
    wire write_data_array; // write enable to cache data array to signal when filling with memory_data
    wire write_tag_array; // write enable to cache tag array to signal when all words are filled in to data array
    wire [15:0] memory_address; // address to read from memory
    wire [2:0] word_cnt;    //what word of the block we are currently getting from memory

    //connections between cache fsm and main memory
    wire [15:0] main_memory_data; //data recieved from main memory at 2 bytes at a time
    wire memory_data_valid; //if the data sent from main memory is valid (from main memory)
    wire [15:0] intermediate_block_address; //one of 8 addresses that we have to fetch from main memory to fill the 16 byte block in the cache


    //cache input stuff
    wire [63:0] selected_line; //the line we select when decoding our index
    wire [7:0] word_enable;

    //useful tools
    wire [7:0] new_meta_input;//the format is {lru_bit, valid_bit, 6 bit tag}
    wire [1:0] cache_hits; //one hot encoding of which ways hit
    wire way_to_access; //which way is being written to or read from

    wire [7:0] metadata_current;  //metadata of block that corresponds to the block we access now
    wire [7:0] metadata_lru;    //metadata of block on the same line as metadata_current but on the way we don't access.
                                // metadata of the block that was least recently used in a set
 



    //if the way we want to access is not this one, set this LRU bit to 1 because the other way was accessed more recently
    assign metadata_lru[7] = 1'b1;

    //just a buffer so input to the data_in doesnt get changed right before it sends it to the metadata array
    dff lru_tag [6:0] (
                .q(metadata_lru[6:0]), 
                .d((way_to_access == 1'b0) ? meta_data_out_way1[6:0] : meta_data_out_way0[6:0]), 
                .wen(1'b1), 
                .clk(~clk), 
                .rst(rst)
    );

    assign metadata_current = way_to_access ? meta_data_out_way1 : meta_data_out_way0;


    //if miss, should use lru (defaults to 0)
    //if hit, use the way that hit
    assign way_to_access = (miss_detected) ? (meta_data_out_way1[7]) : cache_hits[1];

    // Address Decoder
    assign tag = address[15:10];
    assign index = address[9:4];       
    assign offset = address[3:0];

    //meta input should be different when evicting something
    //the format is {most_recent_bit, valid_bit, 6 bit tag}
    //valid specifies that the thing is actuall occupied. 
    //LRU has to be first because its easy to to modify it
    assign new_meta_input = {1'b1, 1'b1, tag};

    assign cache_hits = {tag == meta_data_out_way0[5:0], tag == meta_data_out_way1[5:0]};

    wire write_meta_on_hit = |cache_hits;

    //only miss when we read, and also when (cold miss or no hits)
    assign miss_detected = cache_read & ((~metadata_current[6]) | ~(|cache_hits));



    assign DataOut = (cache_hits[0]) ? data_array_out_way0 : 
                     (cache_hits[1]) ? data_array_out_way1 : 
                     16'h0000;



    decoder_6_64 dec (.in(index), .out(selected_line));

    //makes the word count one-hot for the word enable
    decoder_3_8 dec_word (.in(word_cnt), .out(word_enable));

    //one writes data and the other one has to set lru bit to 1

    /*
    //make metadatas for each way for optimal speed
    MetaDataArray iMeta_way0 (
        .clk(clk), 
        .rst(rst), 
        .DataIn((way_to_access == 1'b0) ? new_meta_input : metadata_lru), 
        .Write(cache_read | cache_write), 
        .BlockEnable({64'h0, selected_line}),  
        .DataOut(meta_data_out_way0)
    );

        MetaDataArray iMeta_way1 (
        .clk(clk), 
        .rst(rst), 
        .DataIn((way_to_access == 1'b1) ? new_meta_input : metadata_lru), 
        .Write(cache_read | cache_write),       
        .BlockEnable({64'h0, selected_line}), 
        .DataOut(meta_data_out_way1)
    );
*/

    MetaDataArray iMeta_way0 (
        .clk(clk), 
        .rst(rst), 
        .DataIn((way_to_access == 1'b0) ? new_meta_input : metadata_lru), 
        .Write((write_meta_on_hit & ~miss_detected)|(write_tag_array & (way_to_access == 1'b0))), 
        .BlockEnable({64'h0, selected_line}),  
        .DataOut(meta_data_out_way0)
    );

    MetaDataArray iMeta_way1 (
        .clk(clk), 
        .rst(rst), 
        .DataIn((way_to_access == 1'b1) ? new_meta_input : metadata_lru), 
        .Write((write_meta_on_hit & ~miss_detected)|(write_tag_array & (way_to_access == 1'b1))),       
        .BlockEnable({64'h0, selected_line}), 
        .DataOut(meta_data_out_way1)
    );

    DataArray iDataArr_way0 (
        .clk(clk), 
        .rst(rst), 
        .DataIn(write_data_array ? main_memory_data : DataIn), //we send our data to the cache cuz write allocate
        .Write(cache_write | write_data_array),     //we always write on a store cuz of write allocate
        .BlockEnable({64'h0, selected_line}), 
        .WordEnable(word_enable), 
        .DataOut(data_array_out_way0)
    );

    DataArray iDataArr_way1 (
        .clk(clk), 
        .rst(rst), 
        .DataIn(DataIn), //we send our data to the cache cuz write allocate
        .Write(cache_write),     //we always write on a store cuz of write allocate
        .BlockEnable({64'h0, selected_line}), 
        .WordEnable(word_enable), 
        .DataOut(data_array_out_way1)
    );



    //
    cache_fill_FSM iCache_fsm(
        //inputs
        .clk(clk),
        .rst_n(~rst),
        .miss_detected(miss_detected), 
        .miss_address(address),
        .memory_data(main_memory_data),
        .memory_data_valid(memory_data_valid),

        //outputs
        .fsm_busy(stall), // asserted while FS-M is busy handling the miss (can be used as pipeline stall signal)
        .write_data_array(write_data_array),  // write enable to cache data array to signal when filling with memory_data
        .write_tag_array(write_tag_array),   // write enable to cache tag array to signal when all words are filled in to data array
        .memory_address(memory_address),    // CHANGED FROM INTERMEDIATE
        .word_cnt(word_cnt)
    );
        
    
    //connection to main memory
    memory4c main_mem(
        .data_out(main_memory_data),
        .data_in(DataIn),
        .addr(memory_address), // CHANGED FROM INTERMEDIATE
        .enable(1'b1),
        .wr(cache_write),
        .clk(clk),
        .rst(rst),
        .data_valid(memory_data_valid)
    );

endmodule