module tb_asynch_fifo;

  localparam FIFO_PTR = 4;
  localparam FIFO_WIDTH = 32;
  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  localparam real WRCLK_PERIOD = 10.0;
  localparam real HALF_WRCLK_PERIOD = WRCLK_PERIOD / 2.0;
  localparam real RDCLK_PERIOD = 16.0;
  localparam real HALF_RDCLK_PERIOD = RDCLK_PERIOD / 2.0;

  reg wrclk;

  reg rstb_wrclk;

  reg write_en;

  reg [FIFO_WIDTH-1:0] write_data;

  reg snapshot_wrptr;

  reg rollback_wrptr;

  reg reset_wrptr;

  reg rdclk;

  reg rstb_rdclk;

  reg read_en;

  wire [FIFO_WIDTH-1:0] read_data;

  reg snapshot_rdptr;

  reg rollback_rdptr;

  reg reset_rdptr;

  wire fifo_full;

  wire fifo_empty;

  wire [FIFO_PTR:0] room_avail;

  wire [FIFO_PTR:0] data_avail;


  asynch_fifo #(
      .FIFO_PTR  (),
      .FIFO_WIDTH()
  ) dut (
      wrclk,

      rstb_wrclk,

      write_en,

      write_data,

      snapshot_wrptr,

      rollback_wrptr,

      reset_wrptr,

      rdclk,

      rstb_rdclk,

      read_en,

      read_data,

      snapshot_rdptr,

      rollback_rdptr,

      reset_rdptr,

      fifo_full,

      fifo_empty,

      room_avail,

      data_avail
  );

  initial begin
    wrclk = 0;
    forever #HALF_WRCLK_PERIOD wrclk = ~wrclk;
  end

  initial begin
    rdclk = 0;
    forever #HALF_RDCLK_PERIOD rdclk = ~rdclk;
  end

  initial begin
    $finish;
  end



endmodule
