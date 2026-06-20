`default_nettype none


//partial full adder for CLA
module PFA(
        input  wire Cin, //carry in
        input  wire A,   //1st operand
        input  wire B,   //2nd operand
        output wire G,   //generate
        output wire P,   //propogate
        output wire S    //output
);
	assign G = A & B;
	assign P = A ^ B;
	assign S = Cin ^ P;
endmodule


//look ahead logic calculates cin for adders
module LA_log3(
        input  wire [2:0] P, //propogate for each pfa
        input  wire [2:0] G, //generate for each pfa
        input  wire Cin,     //carry in
        output wire Pg,      //higher level propogate
        output wire Gg,	     //higher level generate
        output wire [2:0] Cout //needs 4 carry outs
);

	assign Cout[0] = G[0] | (P[0] & Cin);
	assign Cout[1] = G[1] | (P[1] & G[0]) | (P[1] & P[0] & Cin);
	assign Cout[2] = G[2] | (P[2] & G[1]) | (P[2] & P[1] & G[0]) | (P[2] & P[1] & P[0] & Cin);

	assign Gg = Cout[2];
	assign Pg = P[2] & P[1] & P[0];
endmodule

//look ahead logic calculates cin for adders
module LA_log4(
        input  wire [3:0] P, //propogate for each pfa
        input  wire [3:0] G, //generate for each pfa
        input  wire Cin,     //carry in
        output wire Pg,      //higher level propogate
        output wire Gg,	     //higher level generate
        output wire [3:0] Cout //needs 4 carry outs
);

	assign Cout[0] = G[0] | (P[0] & Cin);
	assign Cout[1] = G[1] | (P[1] & G[0]) | (P[1] & P[0] & Cin);
	assign Cout[2] = G[2] | (P[2] & G[1]) | (P[2] & P[1] & G[0]) | (P[2] & P[1] & P[0] & Cin);
	assign Cout[3] = G[3] | (P[3] & G[2]) | (P[3] & P[2] & G[1]) | (P[3] & P[2] & P[1] & G[0]) | (P[3] & P[2] & P[1] & P[0] & Cin);

	assign Gg = Cout[3];
	assign Pg = P[3] & P[2] & P[1] & P[0];
endmodule

module CLA3(
        input  wire [2:0] A, B, 
        input  wire Cin,	
        output wire [2:0] Sum, 
        output wire Cout
);
	wire [2:0] Pr, Gn, carries; //propogates generates and carries made from the PFA and given to the look ahead logic

	//if
	LA_log3 LA1 (.P(Pr), .G(Gn), .Cin(Cin), .Cout(carries),  .Pg(), .Gg());
	PFA iPFA1[2:0] (.A(A), .B(B), .Cin({carries[1:0],Cin}), .G(Gn), .P(Pr), .S(Sum));
	assign Cout = carries[2];
endmodule

//carry look ahead adder 16 bits
module CLA16(
        input  wire [15:0] A, B, 
        input  wire Cin,	
        output wire [15:0] Sum, 
        output wire Cout
);
        //in CLA adder is split into adder and carry logic

	wire [15:0] Pr, Gn, carries;
	wire [3:0] Pbus, Gbus, CarryBus;
	wire Pf, Gf;

	//top level look ahead
	LA_log4 LA_top (.P(Pbus), .G(Gbus), .Cin(Cin), .Cout(CarryBus), .Pg(Pf), .Gg(Gf));
	
	//bottom look aheads
	LA_log4 LA1 (.P(Pr[3:0]),  .G(Gn[3:0]),  .Cin(Cin),         .Cout(carries[3:0]),  .Pg(Pbus[0]), .Gg(Gbus[0]));
	LA_log4 LA2 (.P(Pr[7:4]),  .G(Gn[7:4]),  .Cin(CarryBus[0]), .Cout(carries[7:4]),  .Pg(Pbus[1]), .Gg(Gbus[1]));
	LA_log4 LA3 (.P(Pr[11:8]), .G(Gn[11:8]), .Cin(CarryBus[1]), .Cout(carries[11:8]), .Pg(Pbus[2]), .Gg(Gbus[2]));
	LA_log4 LA4 (.P(Pr[15:12]),.G(Gn[15:12]),.Cin(CarryBus[2]), .Cout(carries[15:12]),.Pg(Pbus[3]), .Gg(Gbus[3]));

	//partial full adders for all look aheads above
	PFA iPFA1 [15:0] (.A(A), .B(B), .Cin({carries[14:0],Cin}), .G(Gn), .P(Pr), .S(Sum));
	
	//final carry
	assign Cout = CarryBus[3];
endmodule


//carry look ahead adder 16 bits
module CLA8(
        input  wire [7:0] A, B, 
        input  wire Cin,	
        output wire [7:0] Sum, 
        output wire Cout
);
        //in CLA adder is split into adder and carry logic

	wire [7:0] Pr, Gn, carries;
	wire [1:0] Ps, Gs; //higher level 
	wire middle_carry; //the carry bit in the middle of the 2 4-CLAS
	wire Pf, Gf;

	
	//bottom look aheads
	LA_log4 LA1 (.P(Pr[3:0]),  .G(Gn[3:0]),  .Cin(Cin),          .Cout(carries[3:0]),  .Pg(Ps[0]), .Gg(Gs[0]));
	LA_log4 LA2 (.P(Pr[7:4]),  .G(Gn[7:4]),  .Cin(middle_carry), .Cout(carries[7:4]),  .Pg(Ps[1]), .Gg(Gs[1]));

	//partial full adders for all look aheads above
	PFA iPFA1 [7:0](.A(A), .B(B), .Cin({carries[6:0],Cin}), .G(Gn), .P(Pr), .S(Sum));
	
	//top level CLA

	//final carry
	assign Cout = (Gs[1]) | (Ps[1] & Gs[0]) | (Ps[1] & Ps[0] & Cin);
endmodule





module CLA4(
        input  wire [3:0] A, B, 
        input  wire Cin,	
        output wire [3:0] Sum, 
        output wire Cout
);
	wire [3:0] Pr, Gn, carries; //propogates generates and carries made from the PFA and given to the look ahead logic

	//if
	LA_log4 LA1 (.P(Pr), .G(Gn), .Cin(Cin), .Cout(carries),  .Pg(), .Gg());
	PFA iPFA1 [3:0](.A(A), .B(B), .Cin({carries[2:0],Cin}), .G(Gn), .P(Pr), .S(Sum));
	assign Cout = carries[3];
endmodule
