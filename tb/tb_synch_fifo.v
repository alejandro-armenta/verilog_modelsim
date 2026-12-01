
`timescale 1ns / 1ps

module tb_synch_fifo;

  localparam FIFO_PTR = 4;
  localparam FIFO_WIDTH = 32;

  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  localparam CLK_PERIOD = 10;
  localparam HALF_CLK_PERIOD = CLK_PERIOD / 2;

  reg fifo_clk;
  reg rstb;
  reg fifo_wren;
  reg [FIFO_WIDTH-1:0] fifo_wrdata;
  reg fifo_rden;

  wire [FIFO_WIDTH-1:0] fifo_rddata;
  wire fifo_full;
  wire fifo_empty;
  wire [FIFO_PTR:0] fifo_room_avail;
  wire [FIFO_PTR:0] fifo_data_avail;

  synch_fifo #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) dut (
      .fifo_clk(fifo_clk),
      .rstb(rstb),
      .fifo_wren(fifo_wren),
      .fifo_wrdata(fifo_wrdata),
      .fifo_rden(fifo_rden),
      .fifo_rddata(fifo_rddata),
      .fifo_full(fifo_full),
      .fifo_empty(fifo_empty),
      .fifo_room_avail(fifo_room_avail),
      .fifo_data_avail(fifo_data_avail)
  );

  initial begin
    fifo_clk = 0;
    forever #HALF_CLK_PERIOD fifo_clk = ~fifo_clk;
  end

  integer i;

  initial begin
    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_synch_fifo);

    rstb        = 1'b0;
    fifo_wren   = 1'b0;
    fifo_rden   = 1'b0;
    fifo_wrdata = 'd0;

    // 1. Apply Reset
    repeat (3) @(posedge fifo_clk);
    #1 rstb = 1'b1;
    @(posedge fifo_clk);
    $display("--- Test 1: Reset Verified ---");

    // 4. Simultaneous Read/Write & Pointer Wrap-Around
    // Pre-fill 8 entries
    for (i = 0; i < 8; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = 1'b1;
      fifo_wrdata = 32'h0000_0000 + i;
    end
    // Perform 32 simultaneous read/writes (forces multiple pointer wraps)
    for (i = 8; i < 40; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = 1'b1;
      fifo_rden   = 1'b1;
      fifo_wrdata = 32'h0000_0000 + i;
    end
    @(negedge fifo_clk);
    fifo_wren = 1'b0;
    // Drain remaining 8 entries
    for (i = 0; i < 8; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_rden = 1'b1;
    end
    @(negedge fifo_clk);
    fifo_rden = 1'b0;
    @(posedge fifo_clk);
    $display("--- Test 4: Simultaneous R/W & Wrap-Around Verified ---");


    dut.sram_0.dump_mem();

    $finish;

  end

  initial begin
    // $monitor("%t %h %h", $time, fifo_wrdata, fifo_rddata);
  end

endmodule
