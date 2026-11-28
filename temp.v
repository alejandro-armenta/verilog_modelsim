`timescale 1ns / 1ps

module tb_binary_to_gray;

  localparam PTR   = 8;
  localparam WIDTH = PTR + 1;

  reg [PTR:0] binary_value;
  wire [PTR:0] gray_value;

  reg [PTR:0] expected_gray;
  integer i;
  integer errors;

  // Instantiate the Device Under Test (DUT)
  binary_to_gray #(
      .PTR(PTR)
  ) dut (
      .binary_value(binary_value),
      .gray_value  (gray_value)
  );

  initial begin
    binary_value = {WIDTH{1'b0}};
    errors = 0;

    $display("Starting exhaustive test for %0d-bit input...", WIDTH);

    // Test all 2^(PTR+1) combinations
    for (i = 0; i < (1 << WIDTH); i = i + 1) begin
      binary_value = i[PTR:0];
      #1;  // Allow combinational logic to settle

      expected_gray = binary_value ^ (binary_value >> 1);

      if (gray_value !== expected_gray) begin
        $display("ERROR at time %0t: binary=%b (%0d) -> got gray=%b, expected=%b", $time,
                 binary_value, binary_value, gray_value, expected_gray);
        errors = errors + 1;
      end
    end

    if (errors == 0) begin
      $display("PASS: All %0d test cases matched expected Gray code.", (1 << WIDTH));
    end else begin
      $display("FAIL: %0d errors found.", errors);
    end

    $finish;
  end

endmodule
