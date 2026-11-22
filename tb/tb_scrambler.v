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

  initial clk = 0;
  always #5 clk = ~clk;

  task send_byte(input [7:0] data, input k);
    begin

      @(negedge clk);

      tx_data = data;
      tx_k = k;

    end
  endtask

  initial begin
    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_scrambler);


    resetb = 0;
    disabl_scram = 0;
    tx_data = 8'h00;
    // es data
    tx_k = 1'b0;

    #25;

    resetb = 1;

    send_byte(8'hBC, 1'b1);

    send_byte(8'h11, 1'b0);

    send_byte(8'h22, 1'b0);

    send_byte(8'h33, 1'b0);

    send_byte(8'h44, 1'b0);

    send_byte(8'h1C, 1'b1);

    send_byte(8'h1C, 1'b1);

    send_byte(8'hAA, 1'b0);

    send_byte(8'hBB, 1'b0);

    send_byte(8'hCC, 1'b0);


    @(negedge clk);

    disabl_scram = 1'b1;

    send_byte(8'h55, 1'b0);

    send_byte(8'h66, 1'b0);

    @(negedge clk);

    disabl_scram = 1'b0;

    send_byte(8'h77, 1'b0);

    repeat (5) @(posedge clk);

    $finish;

  end
endmodule
