module sram #(
    parameter FIFO_PTR = 4,
    FIFO_WIDTH = 32
) (
    wrclk,
    wren,
    rden,
    rdclk,
    wrptr,
    rdptr,
    wrdata,
    rddata
);


  localparam DEPTH = 1 << FIFO_PTR;

  input wrclk;
  input wren;
  input rden;
  input rdclk;

  input [FIFO_PTR-1:0] wrptr;
  input [FIFO_PTR-1:0] rdptr;
  input [FIFO_WIDTH-1:0] wrdata;
  output [FIFO_WIDTH-1:0] rddata;

  reg [FIFO_WIDTH-1:0] rddata;

  reg [FIFO_WIDTH-1:0] mem[DEPTH-1:0];

  always @(posedge wrclk) begin
    if (wren) mem[wrptr] <= wrdata;
  end

  always @(posedge rdclk) begin
    if (rden) rddata <= mem[rdptr];
  end

  initial begin : initialization

    integer i;

    for (i = 0; i < DEPTH; i = i + 1) begin
      mem[i] = 'd0;
    end

  end

  task dump_mem;

    begin : debugging

      integer i;

      for (i = 0; i < DEPTH; i = i + 1) begin
        $displayh(mem[i]);
      end

    end
  endtask

endmodule
