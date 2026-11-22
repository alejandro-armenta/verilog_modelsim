`timescale 1ns / 1ps

module tb_scrambler;

  reg clk;
  reg resetb;
  reg disabl_scram;

  reg [7:0] tx_data;
  reg tx_k;

  wire [7:0] link_data;
  wire link_k;

  wire [7:0] rx_data;
  wire rx_k;

  integer error_count = 0;

  scrambler tx_scrambler (
      .clk(clk),
      .resetb(resetb),
      .data_in(tx_data),
      .k_in(tx_k),
      .disabl_scram(disabl_scram),
      .data_out(link_data),
      .k_out(link_k)
  );

  scrambler rx_scrambler (
      .clk(clk),
      .resetb(resetb),
      .data_in(link_data),
      .k_in(link_k),
      .disabl_scram(disabl_scram),
      .data_out(rx_data),
      .k_out(rx_k)
  );

  initial begin
    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_scrambler);



  end
endmodule
