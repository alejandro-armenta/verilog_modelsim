module automatic tb_asynch_fifo;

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

  task reset_dut;
    begin

      rstb_wrclk = 0;
      rstb_rdclk = 0;

      write_en = 0;
      write_data = 'd0;
      snapshot_wrptr = 0;
      rollback_wrptr = 0;
      reset_wrptr = 0;
      read_en = 0;
      snapshot_rdptr = 0;
      rollback_rdptr = 0;
      reset_rdptr = 0;

      repeat (5) @(posedge wrclk);
      repeat (5) @(posedge rdclk);

      rstb_wrclk = 1;
      rstb_rdclk = 1;

      repeat (3) @(posedge wrclk);
      repeat (3) @(posedge rdclk);


    end
  endtask

  initial begin

    $dumpfile("../simulation.vcd");
    $dumpvars(0, tb_asynch_fifo);

    reset_dut();

    if (fifo_empty !== 1 || fifo_full !== 0 || room_avail !== FIFO_DEPTH || data_avail !== 0)
      $error(
          "TEST 1 FAILED unexpected reset flags fifo_empty = %b fifo_full = %b room_avail = %d data_avail = %d",
          fifo_empty,
          fifo_full,
          room_avail,
          data_avail
      );
    else
      $display(
          "TEST 1 SUCCESS expected reset flags fifo_empty = %b fifo_full = %b room_avail = %d data_avail = %d",
          fifo_empty,
          fifo_full,
          room_avail,
          data_avail
      );



    $finish;
  end



endmodule
