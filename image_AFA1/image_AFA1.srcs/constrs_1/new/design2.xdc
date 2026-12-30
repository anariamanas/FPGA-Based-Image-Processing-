create_clock -period 20.000 -name axi_clk -waveform {0.000 10.000} [get_ports -filter { NAME =~  "*axi_clk*" && DIRECTION == "IN" }]

