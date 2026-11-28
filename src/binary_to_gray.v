module binary_to_gray #(
    parameter PTR = 8
) (
    binary_value,
    gray_value
);

  // PTR+1 size

  input [PTR:0] binary_value;

  output [PTR:0] gray_value;

  wire [PTR:0] gray_value;

  // funciona en modelo de  compilacion 

  generate

    genvar i;

    for (i = 0; i < PTR; i = i + 1) begin
      assign gray_value[i] = binary_value[i] ^ binary_value[i+1];
    end

  endgenerate

  // the most significant bit is passing straight through
  assign gray_value[PTR] = binary_value[PTR];

endmodule
