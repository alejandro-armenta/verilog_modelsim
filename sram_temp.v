module sram #(
    parameter FIFO_PTR   = 4,
    parameter FIFO_WIDTH = 32
) (
    input                       wrclk,
    input                       wren,
    input      [  FIFO_PTR-1:0] wrptr,
    input      [FIFO_WIDTH-1:0] wrdata,
    input                       rdclk,
    input                       rden,
    input      [  FIFO_PTR-1:0] rdptr,
    output reg [FIFO_WIDTH-1:0] rddata
);

  localparam DEPTH = 1 << FIFO_PTR;

  // Memory array (inferred as Block RAM by synthesis tools)
  reg [FIFO_WIDTH-1:0] mem[0:DEPTH-1];

  // Synchronous write port
  always @(posedge wrclk) begin
    if (wren) begin
      mem[wrptr] <= wrdata;
    end
  end

  // Synchronous read port (1-clock-cycle read latency)
  always @(posedge rdclk) begin
    if (rden) begin
      rddata <= mem[rdptr];
    end
  end

endmodule
