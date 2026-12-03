module sram #(
    parameter FIFO_PTR   = 4,
    parameter FIFO_WIDTH = 32
) (
    input wire                  wrclk,
    input wire                  wren,
    input wire [  FIFO_PTR-1:0] wrptr,
    input wire [FIFO_WIDTH-1:0] wrdata,

    input  wire                  rdclk,
    input  wire                  rden,
    input  wire [  FIFO_PTR-1:0] rdptr,
    output reg  [FIFO_WIDTH-1:0] rddata
);

  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  // Dual-port memory array (infers Block RAM / distributed RAM in synthesis)
  reg [FIFO_WIDTH-1:0] mem[0:FIFO_DEPTH-1];

  // Write port (synchronous to wrclk)
  always @(posedge wrclk) begin
    if (wren) begin
      mem[wrptr] <= wrdata;
    end
  end

  // Read port (synchronous to rdclk)
  always @(posedge rdclk) begin
    if (rden) begin
      rddata <= mem[rdptr];
    end
  end

endmodule
