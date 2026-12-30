module FullBitAdder(
	input a,
	input b,
	input c_in,
	
	output sum,
	output c_out
);

    wire w[6:0];

    //summer circuit
    not(w[0],a); //~a
    not(w[1],b); //~b
    not(w[2],c_in); //~c
    and(w[3],w[0],b);   //(~a&b)
    and(w[4],w[1],a);   //(a&~b)
    or(w[5],w[3],w[4]); //((~a&b) | (a&~b))
    and(sum,w[5],w[2]); //((~a&b) | (a&~b)) | ~c

    //carry circuit
    or(w[6],a,b);
    and(c_out,w[6],c_in);
endmodule