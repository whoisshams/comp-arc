`default_nettype none

module cache_fill_fsm_tb();
        integer TEST_NUM;

        reg clk;
        reg rst_n;
        reg miss_detected;
        reg [15:0] miss_address;
        reg [15:0] memory_data;
        reg memory_data_valid;

        wire fsm_busy;
        wire write_data_array;
        wire write_tag_array;
        wire [15:0] memory_address;

        cache_fill_FSM DUT(
                .clk(clk),
                .rst_n(rst_n),
                .miss_detected(miss_detected),
                .miss_address(miss_address),
                .fsm_busy(fsm_busy),
                .write_data_array(write_data_array),
                .write_tag_array(write_tag_array),
                .memory_address(memory_address),
                .memory_data(memory_data),
                .memory_data_valid(memory_data_valid)
        );

        reg [63:0] mem;
        integer i;

        initial begin
                clk = 0;
                rst_n = 1;
                miss_detected = 0;
                miss_address = 0;
                memory_data = 0;
                memory_data_valid = 0;
                mem = 0;

                @(negedge clk) rst_n = 0;
                @(negedge clk) rst_n = 1;

                TEST_NUM = 1;
                @(negedge clk) begin
                        miss_detected = 0;
                        miss_address = 100;
                        memory_data = 0;
                        memory_data_valid = 0;
                end
                @(posedge clk) begin
                        #2;
                        if (fsm_busy !== 0) begin
                                $strobe("test#%d failed: fsm_busy is not 0", TEST_NUM);
                                #1 $stop;
                        end
                end

                TEST_NUM = 2;
                @(negedge clk) begin
                        miss_detected = 1;
                        miss_address = 85;
                        memory_data = 0;
                        memory_data_valid = 0;
                end
                @(posedge clk) begin
                        #2;
                        if (fsm_busy !== 1) begin
                                $strobe("test#%d failed: fsm_busy is not 1", TEST_NUM);
                                #1 $stop;
                        end
                        mem = mem << 8;
                        mem[7:0] = 8'haa;
                end

                TEST_NUM = 3;
                for (i = 0; i < 7; i = i + 1) begin
                        @(negedge clk) begin
                                miss_detected = 0;
                                miss_address = 0;
                                memory_data = i + 1;
                                memory_data_valid = 1'b1;
                        end
                        @(posedge clk) begin
                                #2;
                                if (fsm_busy !== 1) begin
                                        $strobe("test#%d failed: fsm_busy is not 1 ", TEST_NUM);
                                        #1 $stop;
                                end
                                mem = mem << 8;
                                mem[7:0] = i + i * 16;
                                if (memory_address !== 85) begin
                                        $strobe("test#%d failed: its not writing to the correct address ", TEST_NUM);
                                        #1 $stop;
                                end
                        end
                end

                TEST_NUM = 4;
                @(negedge clk) begin
                        miss_detected = 0;
                        miss_address = 0;
                        memory_data = 0;
                        memory_data_valid = 0;
                end
                @(posedge clk) begin
                        #2;
                        if (fsm_busy !== 0) begin
                                $strobe("test#%d failed: fsm_busy is not 0", TEST_NUM);
                                #1 $stop;
                        end
                end

                $strobe("Yahoo! all tests pass!");
                #1 $stop();
        end

        always #5 clk = ~clk;
endmodule
