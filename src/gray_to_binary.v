module gray_to_binary #(
    parameter PTR = 8
) (
    gray_value,
    binary_value
);

  input [PTR:0] gray_value;
  output [PTR:0] binary_value;

  wire [PTR:0] binary_value;

  // the most significant bit is passing straight through and this is the first  to be made since all the other depend on this.
  assign binary_value[PTR] = gray_value[PTR];

  generate

    genvar i;

    for (i = 0; i < PTR; i = i + 1) begin
      assign binary_value[i] = binary_value[i+1] ^ gray_value[i];
    end

  endgenerate

endmodule
