//Full Adder AFA2

module FullBitAdder(
    input a,
	input b,
	input c_in,
	
	output sum,
	output c_out
);

    wire w[2:0];

    //summer circuit
    not(w[0],a);
	and(w[1],b,c_in);
	or(sum,w[0],w[1]);

    //carry generator circuit
    or(w[2],a,w[1]);
	and(c_out,w[2],w[1]);

endmodule