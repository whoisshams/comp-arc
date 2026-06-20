`default_nettype none

`default_nettype none



module ReadDecoder_4_16(
        input  wire [3:0] RegId, 
        output wire [15:0] Wordline
);
        
        //inefficient but simple to type
        assign Wordline = {
                (RegId == 4'hF),//minterm for 0000
                (RegId == 4'hE),
                (RegId == 4'hD),
                (RegId == 4'hC),
                (RegId == 4'hB),
                (RegId == 4'hA),
                (RegId == 4'h9),
                (RegId == 4'h8),
                (RegId == 4'h7),
                (RegId == 4'h6),
                (RegId == 4'h5),
                (RegId == 4'h4),
                (RegId == 4'h3),
                (RegId == 4'h2),
                (RegId == 4'h1),
                (RegId == 4'h0)
        };
endmodule

module WriteDecoder_4_16(
        input  wire [3:0] RegId, 
        input  wire WriteReg, 
        output wire [15:0] Wordline
);

        assign Wordline = (WriteReg) ? {
                (RegId == 4'hF),//minterm for 0000
                (RegId == 4'hE),
                (RegId == 4'hD),
                (RegId == 4'hC),
                (RegId == 4'hB),
                (RegId == 4'hA),
                (RegId == 4'h9),
                (RegId == 4'h8),
                (RegId == 4'h7),
                (RegId == 4'h6),
                (RegId == 4'h5),
                (RegId == 4'h4),
                (RegId == 4'h3),
                (RegId == 4'h2),
                (RegId == 4'h1),
                (RegId == 4'h0)
        } : 16'h0; // if write reg isn't on, no bitcell is enabled
endmodule

//d flip flop wrapper with tristate buffers
module BitCell( 
        input wire clk,  
        input wire rst, 
        input wire D, 
        input wire WriteEnable, 
        input wire ReadEnable1, 
        input wire ReadEnable2, 
        inout wire Bitline1, 
        inout wire Bitline2
);
        wire q;
        dff flop (.q(q), .d(D), .wen(WriteEnable), .clk(clk), .rst(rst));
        assign Bitline1 = ReadEnable1 ? ((WriteEnable) ? D : q) : 1'bZ;
        assign Bitline2 = ReadEnable2 ? ((WriteEnable) ? D : q) : 1'bZ;
endmodule

//made up of 16 bit-cells
module Register( 
        input wire clk,  
        input wire rst, 
        input wire [15:0] D, //destdata
        input wire WriteReg, 
        input wire ReadEnable1, 
        input wire ReadEnable2, 
        inout wire [15:0] Bitline1, 
        inout wire [15:0] Bitline2
);

        //anything that does not recieve a replicated 1 bit signal is spread out across a high width signal
        BitCell bc [15:0] ( 
                .clk({16{clk}}),
                .rst({16{rst}}),
                .D(D),
                .WriteEnable({16{WriteReg}}),
                .ReadEnable1({16{ReadEnable1}}),
                .ReadEnable2({16{ReadEnable2}}),
                .Bitline1(Bitline1), 
                .Bitline2(Bitline2)
        );
endmodule

//16 by 16 register file with 2 reads and 1 write. 
module RegisterFile(
        input wire clk, 
        input wire rst, 
        input wire [3:0] SrcReg1,   //what reg should SrcData1 output
        input wire [3:0] SrcReg2,   //what reg should SrcData2 output
        input wire [3:0] DstReg,    //what reg should be overwritten if writereg = 1
        input wire WriteReg,        //whether the write reg should be changed to dstdata 
        input wire [15:0] DstData,  //what to write in dstreg
        inout wire [15:0] SrcData1, //what is in SrcData1's register
        inout wire [15:0] SrcData2  //what is in SrcData2's register
);
        //one-hot. One if that register should be written
        wire [15:0] WordlineW;

        wire [15:0] WordlineR1;
        wire [15:0] WordlineR2;

        ReadDecoder_4_16 r1dec(
                .RegId(SrcReg1),
                .Wordline(WordlineR1)
        );

        ReadDecoder_4_16 r2dec(
                .RegId(SrcReg2),
                .Wordline(WordlineR2)
        );


        //chooses which register to write
        WriteDecoder_4_16 wdec(
                .RegId(DstReg),
                .WriteReg(WriteReg),
                .Wordline(WordlineW)
        );

        //what the regs drive to change the srcdata1 or srcdata2
        //which shows that the data at the address srcreg1 is
        wire [15:0] Bitline1 [15:0];
        wire [15:0] Bitline2 [15:0];

        //a 16 bit word
        Register regs [15:0] (
                .clk({16{clk}}),
                .rst({16{rst}}),
                .D(DstData),
                .WriteReg(WordlineW),
                .ReadEnable1(WordlineR1),
                .ReadEnable2(WordlineR2),
                .Bitline1(SrcData1),    //all bitlines connect to the src data
                .Bitline2(SrcData2)
        );


endmodule

