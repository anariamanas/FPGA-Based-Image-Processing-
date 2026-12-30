//Full Adder AFA3

module FullBitAdder(
    input a,
	input b,
	input c_in,
	
	output sum,
	output c_out
);

    wire w[2:0];

    //summer circuit
    not(w[0],c_in);
	and(w[1],a,b);
	or(sum,w[0],w[1]);

    //carry generator circuit
    assign c_out = a;

endmodule