//Full Adder EAFA1

module FullBitAdder(
    input a,
	input b,
	input c_in,
	
	output sum,
	output c_out
);

    wire w[5:0];

    //summer circuit
   
   and(w[0],b,c_in);
   or(w[1],b,c_in);
   and(w[2],w[1],a);
   or(sum,w[0],w[2]);
   
    //carry generator circuit

	and(w[3],a,b);
	and(w[4],a,c_in);
	or(w[5],w[4],w[3]);
	or(c_out,w[5],w[0]);
endmodule