
`timescale 1ns / 1ps

module tb_synch_fifo;

  localparam FIFO_PTR = 3;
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

    rstb = 0;
    fifo_wren = 0;
    fifo_rden = 0;
    fifo_wrdata = 'd0;

    @(posedge fifo_clk);

    rstb = 1;

    $display(fifo_full, fifo_empty);

    // 16 entradas a 32 bits
    dut.sram_0.dump_mem();

    @(posedge fifo_clk);


    for (i = 1; i <= FIFO_DEPTH; i = i + 1) begin

      @(negedge fifo_clk);

      fifo_wren   = 1'b1;

      fifo_wrdata = i;

    end

    @(posedge fifo_clk);

    fifo_wren = 0;

    #1;

    dut.sram_0.dump_mem();

    $display(fifo_full, fifo_empty);

    for (i = 0; i <= FIFO_DEPTH; i = i + 1) begin

      @(negedge fifo_clk);

      fifo_rden = 1'b1;

      @(posedge fifo_clk);
      #1;

      $display($time,, fifo_rddata);

    end

    fifo_rden = 0;
    repeat (3) @(posedge fifo_clk);


    $display(fifo_full, fifo_empty);

    dut.sram_0.dump_mem();

    for (i = 0; i <= FIFO_DEPTH; i = i + 1) begin

      @(negedge fifo_clk);

      fifo_wren   = 1'b1;

      fifo_wrdata = i + 10;

    end

    repeat (3) @(posedge fifo_clk);

    fifo_wren = 0;

    #1;

    dut.sram_0.dump_mem();

    $display(fifo_full, fifo_empty);

    $finish;

  end


endmodule
