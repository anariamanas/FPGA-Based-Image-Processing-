//Full Adder EAFA2

module FullBitAdder(
    input a,
	input b,
	input c_in,
	
	output sum,
	output c_out
);

    wire w[5:0];

    //summer circuit
    not(w[4],c_out);
	and(sum,w[4],c_in);

    //carry generator circuit
    and(w[0],a,b);
	and(w[1],b,c_in);
	and(w[2],a,c_in);
	or(w[3],w[0],w[1]);
	or(c_out,w[3],w[2]);

endmodule