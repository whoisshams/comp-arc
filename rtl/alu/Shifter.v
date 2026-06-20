module Shifter (Shift_Out, Shift_In, Shift_Val, Mode);

input [15:0] Shift_In;	 // This is the input data to perform shift operation on
input [3:0] Shift_Val; 	// Shift amount (used to shift the input data)
input Mode; 	// To indicate 0=SLL or 1=SRA
output [15:0] Shift_Out; 	// Shifted output data

wire [15:0] shiftLeft, shiftRight;

wire [15:0] shift8, shift4, shift2, shift1;

// When doing SLL, fill in array with zeros after shift left, for SRA preserve sign bit.


// Shift by 8
assign shift8 = Shift_Val[3] ? 
        (Mode ? {{8{Shift_In[15]}}, Shift_In[15:8]} : {Shift_In[7:0], 8'b0}) : Shift_In;

// Shift by 4
assign shift4 = Shift_Val[2] ? 
        (Mode ? {{4{shift8[15]}}, shift8[15:4]} : {shift8[11:0], 4'b0}) : shift8;

// Shift by 2
assign shift2 = Shift_Val[1] ? 
        (Mode ? {{2{shift4[15]}}, shift4[15:2]} : {shift4[13:0], 2'b0}) : shift4;

// Shift by 1
assign shift1 = Shift_Val[0] ? 
        (Mode ? {{1{shift2[15]}}, shift2[15:1]} : {shift2[14:0], 1'b0}) : shift2;

assign Shift_Out = shift1;

endmodule