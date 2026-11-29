`timescale 1ns / 1ps

module tb_binary_to_gray;

  localparam PTR   = 8;
  localparam WIDTH = PTR + 1;

  reg  [PTR:0] binary_value;
  wire [PTR:0] gray_value;

  reg  [PTR:0] expected_gray;

  // todo es combinacional es instantaneo no hay un clock

  binary_to_gray #(
      .PTR(PTR)
  ) dut (
      .binary_value(binary_value),
      .gray_value  (gray_value)
  );

  integer i;
  integer value = (1 << WIDTH);


  initial begin

    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_binary_to_gray);

    binary_value = {WIDTH{1'b0}};

    for (i = 0; i < value; i = i + 1) begin

      binary_value = i[PTR:0];
      #1;

      expected_gray = binary_value ^ (binary_value >> 1);

      if (gray_value !== expected_gray) begin
        $display("ERROR");
      end

    end

    $finish;

  end

endmodule
