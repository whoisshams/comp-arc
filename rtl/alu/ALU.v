`default_nettype none

//DEPENDENCIES
//CLAs.sv
//D-Flip-Flop.V
//Red.v


// homework PSA with saturation and CLA
//also implements RED using the CLAS in there
//splits the 16 bit number into 4 4-bit numbers and does 4 4-bit additions in parallel
module PSAREDsat_16 (
        output wire [15:0]Sum,  //output
        output wire Err,        //if it overflows, this is high
        input wire [15:0] A,    //first operand
        input wire [15:0] B,    //second operand
        input wire red          //1 if instruction is REDUCTION 0 if it is PADDSB
);

        
        wire [3:0] overflows; //overflow for each of the 4 results

        wire [3:0] basic_sums4 [3:0]; //all the 4-bit individual sums of each summer
        wire [4:0] red_b_sums5 [3:0]; //all the 5 bit sums for the bottom of RED
        wire [7:0] red_m_sums8 [1:0]; //the two 8-bit sums from the middle RED adders
        wire [7:0] red_t_sums8;       //the final 8 bit sum for the RED tree

        wire [3:0] carries; //carries of the results. Used to construct the 4 5-bit results of the RED operation


        wire [15:0] Paddsb_sum; //result of the paddsb
        wire [15:0] Red_sum; //result of the red

        // the CLA adders that are at the base of the CLA tree for RED
        // these also compute the PADDSB
        CLA4 ibase_adders [3:0](
                .A(A),
                .B(B),
                .Cin(4'h0),
                .Sum(basic_sums4),
                .Cout(carries)
        );

        //the signs of each of the 4-bit As, 4-bit Bs and 4-bit results
        //these are all for the base adders
        wire [3:0] sA;
        wire [3:0] sB;
        wire [3:0] sO;

        assign sA = {A[15], A[11], A[7], A[3]};
        assign sB = {B[15], B[11], B[7], B[3]};
        assign sO = {basic_sums4[3][3], basic_sums4[2][3], basic_sums4[1][3], basic_sums4[0][3]};

        assign overflows[0] = (sA[0] == sB[0]) & (sA[0] != sO[0]);
        assign overflows[1] = (sA[1] == sB[1]) & (sA[1] != sO[1]);
        assign overflows[2] = (sA[2] == sB[2]) & (sA[2] != sO[2]);
        assign overflows[3] = (sA[3] == sB[3]) & (sA[3] != sO[3]);

        assign Err = |overflows;




        //paddsb is just basics sums but saturated
        assign Paddsb_sum = {
                (overflows[3]) ? (sA[3] ? 4'h8 : 4'h7) : (basic_sums4[3]),
                (overflows[2]) ? (sA[2] ? 4'h8 : 4'h7) : (basic_sums4[2]),
                (overflows[1]) ? (sA[1] ? 4'h8 : 4'h7) : (basic_sums4[1]),
                (overflows[0]) ? (sA[0] ? 4'h8 : 4'h7) : (basic_sums4[0])
                
        };


        //calculate the bottom RED sums of the tree
        assign red_b_sums5[0] = {carries[0], basic_sums4[0]};
        assign red_b_sums5[1] = {carries[1], basic_sums4[1]};
        assign red_b_sums5[2] = {carries[2], basic_sums4[2]};
        assign red_b_sums5[3] = {carries[3], basic_sums4[3]};


        CLA8 imid_adder1 (
                .A({{3{red_b_sums5[0][4]}}, red_b_sums5[0]}), //sign extended 
                .B({{3{red_b_sums5[1][4]}}, red_b_sums5[1]}), 
                .Cin(1'b0),	
                .Sum(red_m_sums8[0]), 
                .Cout()        //dont care about cout because this takes in two 5-bit numbers
        );

        CLA8 imid_adder2 (
                .A({{3{red_b_sums5[2][4]}}, red_b_sums5[2]}), //sign extended
                .B({{3{red_b_sums5[3][4]}}, red_b_sums5[3]}), 
                .Cin(1'b0),	
                .Sum(red_m_sums8[1]), 
                .Cout()        //dont care about cout because this takes in two 5-bit numbers
        );

        CLA8 itop_adder (
                .A(red_m_sums8[0]), //sign extended
                .B(red_m_sums8[1]), 
                .Cin(1'b0),	
                .Sum(red_t_sums8), 
                .Cout()        //dont care about cout because overflow is impossible (max 7 bit output)
        );

        assign Red_sum = {{8{red_t_sums8[7]}}, red_t_sums8};

        assign Sum = (red) ? Red_sum : Paddsb_sum;

endmodule

//adder and subber together. 16 bits. does A-B
//SATURATES TO HIGHEST NUMBER
module Addsubsat_16(
	input wire [15:0] A, 
        input wire [15:0] B,
	input  wire Sub,        // if 1, do A-B
	output wire [15:0] Out, // output
	output wire Ovfl //To indicate overflow
);

        wire [15:0] cla_out; //output of CLA. This is different from output because of saturation

        //adder
        CLA16 icla16(
                .A(A), 
                .B((Sub) ? ~B : B), 
                .Cin(Sub),	
                .Sum(cla_out), 
                .Cout()
        );


        //signs of A, B, and Out. If 1, they are negative
        wire sA;
        wire sB;
        wire sO; 
        
        assign sA = A[15];
        assign sB = B[15];
        assign sO = cla_out[15];

        //TODO: this might be wrong VERIFY IT
        assign Ovfl = (Sub) ? 
                        ((sA != sB) & (sA != sO)) 
                : 
                        ((sA == sB) & (sA != sO));

        //saturation logic
        assign Out = Ovfl ? (sA ? 16'h8000 : 16'H7FFF) : cla_out;

endmodule


//rotate right
module ROR (
        input  wire [15:0] ROR_in,      // Input data to perform rotate operation on
        input  wire [3:0]  ROR_amnt,    // Rotate amount (4-bit immediate)
        output wire [15:0] ROR_out      // Rotated output data
);

        wire [15:0] i_ror [2:0]; // Intermediate rotated values

        // Rotate right by 1 bit if ROR_amnt[0] is set; use the bit shifted out (bit0) as the new MSB
        assign i_ror[0] = (ROR_amnt[0]) ? { ROR_in[0], ROR_in[15:1] } : ROR_in;
        
        // Rotate right by 2 bits if ROR_amnt[1] is set; use the two LSB bits of i_ror[0]
        assign i_ror[1] = (ROR_amnt[1]) ? { i_ror[0][1:0], i_ror[0][15:2] } : i_ror[0];
        
        // Rotate right by 4 bits if ROR_amnt[2] is set; use the four LSB bits of i_ror[0]
        assign i_ror[2] = (ROR_amnt[2]) ? { i_ror[1][3:0], i_ror[1][15:4] } : i_ror[1];
        
        // Rotate right by 8 bits if ROR_amnt[3] is set; use the eight LSB bits of i_ror[2]
        assign ROR_out  = (ROR_amnt[3]) ? { i_ror[2][7:0], i_ror[2][15:8] } : i_ror[2];

endmodule


//FLAGS ARE STORED IN ALU
//ADD AND SUB AND PADDSB RESULTS SATURATE
module alu(
        input  wire [15:0] A,           //Rs input (or Rd given llb or lhb)
        input  wire [15:0] B,           //Rt input or immediate (for imm, only pay attention to lower 8 bits)
        input  wire [3:0] Op,           //opcode

        output reg  [15:0] Out          //output of ALU
);




        wire [15:0] ror_out;           //output of rotator
        wire [15:0] shft_out;          //output of shifter
        wire [15:0] mem_addr;           //address of memory that the lw or sw sends to the mem
        wire [15:0] addsub_out;          //output of addsub
        wire addsub_overflow;          //if the current addsub operands made an overflow

        
        wire [15:0] psared_out;         //output of paddsb or RED
        wire paddsb_overflow;              //if the paddsb overflowed

        Shifter i_shifter (
                .Shift_Out(shft_out),        
                .Shift_In(A),           // Rs
                .Shift_Val(B[3:0]),     // only 4 bits of extended IMM get shifted
                .Mode(Op[0])            //shifter allows (0 = SLL) or (1 = SRA)
        );

        ROR i_ror (
                .ROR_in(A),
                .ROR_amnt(B[3:0]),
                .ROR_out(ror_out)
        );


        //memaddr is specified to be calculated as Rs & 0xFFFE + signext(4imm) <<1 given LW or SW

        Addsubsat_16 i_addsub(
	        .A(Op[3] ? {A & 16'hFFFE} : A), //if lw or sw do the operation Rs & 0xFFFE
                .B(Op[3] ? {{11{B[3]}}, B[3:0], 1'b0} : B), //if lw or sw  signext(4imm)
	        .Sub((Op[0] & ~Op[3])),
	        .Out(addsub_out),
	        .Ovfl(addsub_overflow)
        );

            


        PSAREDsat_16 i_psa(
                .Sum(psared_out),
                .Err(paddsb_overflow),
                .A(A),
                .B(B),
                .red(~Op[2])
        );

        
        //optimized case statement
        always @(*) begin
                case (Op)
                        4'b1001, 4'b1000, 4'b0001, 4'b0000: Out = addsub_out;         
                        4'b0101, 4'b0100: Out = shft_out;           
                        4'b0111, 4'b0011: Out = psared_out;         
                        4'b0010: Out = A ^ B;              
                        4'b0110: Out = ror_out;            
                        4'b1010: Out = {A[15:8], B[7:0]};  
                        4'b1011: Out = {B[7:0], A[7:0]};   

                        //if it is handled by the datapath, do nothing
                        default: begin//hlt, pcs, b, br are handled by datapath
                        end
                endcase
        end


endmodule