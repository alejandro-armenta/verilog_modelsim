`timescale 1ns / 1ps

module tb_binary_to_gray;

  localparam PTR = 8;

  reg  [PTR:0] binary_value;
  wire [PTR:0] gray_value;

  // todo es combinacional es instantaneo no hay un clock

  binary_to_gray #(
      .PTR(PTR)
  ) dut (
      .binary_value(binary_value),
      .gray_value  (gray_value)
  );

  initial begin

  end

endmodule
