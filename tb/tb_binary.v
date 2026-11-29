`timescale 1ns / 1ps

module tb_binary_to_gray;

  localparam PTR   = 8;
  localparam WIDTH = PTR + 1;

  reg [PTR:0] src_binary_value;
  wire [PTR:0] gray_value;
  wire [PTR:0] dest_binary_value;

  integer i;
  integer value = (1 << WIDTH);

  binary_to_gray #(
      .PTR(PTR)
  ) binary_to_gray_0 (
      .binary_value(src_binary_value),
      .gray_value  (gray_value)
  );

  gray_to_binary #(
      .PTR(PTR)
  ) gray_to_binary_0 (
      .gray_value  (gray_value),
      .binary_value(dest_binary_value)
  );

  initial begin

    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_binary_to_gray);

    src_binary_value = {WIDTH{1'b0}};

    for (i = 0; i < value; i = i + 1) begin

      src_binary_value = i[PTR:0];
      #1;

      if (dest_binary_value !== src_binary_value) begin
        $display("ERROR");
      end else begin
        $display("SUCCESS");
      end

    end

    $finish;

  end

endmodule
