module asynch_fifo #(
    parameter FIFO_PTR = 4,
    FIFO_WIDTH = 32
) (
    input wire wrclk,

    input wire rstb_wrclk,

    input wire write_en,

    input wire [FIFO_WIDTH-1:0] write_data,

    input wire snapshot_wrptr,

    input wire rollback_wrptr,

    input wire reset_wrptr,

    input wire rdclk,

    input wire rstb_rdclk,

    input wire read_en,

    output wire [FIFO_WIDTH-1:0] read_data,

    input wire snapshot_rdptr,

    input wire rollback_rdptr,

    input wire reset_rdptr,

    output reg fifo_full,

    output reg fifo_empty,

    output reg [FIFO_PTR:0] room_avail,

    output reg [FIFO_PTR:0] data_avail
);

  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  localparam FIFO_TWICEDEPTH_MINUS1 = (2 * FIFO_DEPTH) - 1;

  wire safe_write_en = write_en && !fifo_full;

  wire safe_read_en = read_en && !fifo_empty;

  // begin write logic
  // ////////////////////////////////////////////////////////////////////////////////////////

  reg [FIFO_PTR:0] wr_ptr_wab, wr_ptr_wab_nxt;  //registro de punteros con wraparaound bit

  reg  [  FIFO_PTR:0] wr_ptr_snapshot_value;  //registro para valor guardado de snapshot

  wire [  FIFO_PTR:0] wr_ptr_snapshot_value_nxt;  //wire para valor guardado de snapshot

  wire [FIFO_PTR-1:0] wr_ptr;  // wire para puntero original

  assign wr_ptr_snapshot_value_nxt = snapshot_wrptr ? wr_ptr_wab : wr_ptr_snapshot_value;

  always @(*) begin

    wr_ptr_wab_nxt = wr_ptr_wab;

    if (reset_wrptr) wr_ptr_wab_nxt = 'd0;

    else if (rollback_wrptr) wr_ptr_wab_nxt = wr_ptr_snapshot_value;

    else if (safe_write_en && (wr_ptr_wab == FIFO_TWICEDEPTH_MINUS1)) wr_ptr_wab_nxt = 'd0;

    else if (safe_write_en) wr_ptr_wab_nxt = wr_ptr_wab + 1;

  end

  always @(posedge wrclk or negedge rstb_wrclk) begin

    if (!rstb_wrclk) begin

      wr_ptr_wab <= 'd0;
      wr_ptr_snapshot_value <= 'd0;

    end else begin

      wr_ptr_wab <= wr_ptr_wab_nxt;
      wr_ptr_snapshot_value <= wr_ptr_snapshot_value_nxt;

    end

  end

  reg  [FIFO_PTR:0] wr_ptr_wab_gray;

  wire [FIFO_PTR:0] wr_ptr_wab_gray_nxt;

  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_wr (
      .binary_value(wr_ptr_wab_nxt),
      .gray_value  (wr_ptr_wab_gray_nxt)
  );

  always @(posedge wrclk or negedge rstb_wrclk) begin : flopbeforetransitiontoreaddomain

    if (!rstb_wrclk) begin

      wr_ptr_wab_gray <= 'd0;

    end else begin

      wr_ptr_wab_gray <= wr_ptr_wab_gray_nxt;

    end

  end : flopbeforetransitiontoreaddomain

  reg [FIFO_PTR:0] wr_ptr_wab_gray_sync1;

  reg [FIFO_PTR:0] wr_ptr_wab_gray_sync2;

  always @(posedge rdclk or negedge rstb_rdclk) begin : wr_ptr_two_stage_synchronizer_rdclk

    if (!rstb_rdclk) begin

      wr_ptr_wab_gray_sync1 <= 'd0;
      wr_ptr_wab_gray_sync2 <= 'd0;

    end else begin

      wr_ptr_wab_gray_sync1 <= wr_ptr_wab_gray;
      wr_ptr_wab_gray_sync2 <= wr_ptr_wab_gray_sync1;

    end

  end : wr_ptr_two_stage_synchronizer_rdclk

  reg [FIFO_PTR:0] wr_ptr_wab_rdclk;  //this is read pointer on write clock domain 

  wire [FIFO_PTR:0] wr_ptr_wab_rdclk_nxt;  //this is wire output from gray to binary transition on write clock domain for read pointer.

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_wr (
      .gray_value  (wr_ptr_wab_gray_sync2),
      .binary_value(wr_ptr_wab_rdclk_nxt)
  );

  always @(posedge rdclk or negedge rstb_rdclk) begin : write_pointer_rdclk

    if (!rstb_rdclk) begin
      wr_ptr_wab_rdclk <= 'd0;
    end else begin
      wr_ptr_wab_rdclk <= wr_ptr_wab_rdclk_nxt;
    end

  end : write_pointer_rdclk

  // end write logic
  // ////////////////////////////////////////////////////////////////////////////////////////


  // begin read logic
  // ////////////////////////////////////////////////////////////////////////////////////////

  reg [FIFO_PTR:0] rd_ptr_wab, rd_ptr_wab_nxt;  //registro de punteros con wraparaound bit

  reg  [  FIFO_PTR:0] rd_ptr_snapshot_value;  //registro para valor guardado de snapshot

  wire [  FIFO_PTR:0] rd_ptr_snapshot_value_nxt;  //wire para valor guardado de snapshot

  wire [FIFO_PTR-1:0] rd_ptr;  // wire para puntero original

  assign rd_ptr_snapshot_value_nxt = snapshot_rdptr ? rd_ptr_wab : rd_ptr_snapshot_value;

  always @(*) begin

    rd_ptr_wab_nxt = rd_ptr_wab;

    if (reset_rdptr) rd_ptr_wab_nxt = 'd0;

    else if (rollback_rdptr) rd_ptr_wab_nxt = rd_ptr_snapshot_value;

    // este es un rollback
    else if (read_en && (rd_ptr_wab == FIFO_TWICEDEPTH_MINUS1)) rd_ptr_wab_nxt = 'd0;

    else if (read_en) rd_ptr_wab_nxt = rd_ptr_wab + 1;

  end

  always @(posedge rdclk or negedge rstb_rdclk) begin

    if (!rstb_rdclk) begin

      rd_ptr_wab <= 'd0;
      rd_ptr_snapshot_value <= 'd0;

    end else begin

      rd_ptr_wab <= rd_ptr_wab_nxt;
      rd_ptr_snapshot_value <= rd_ptr_snapshot_value_nxt;

    end

  end

  reg  [FIFO_PTR:0] rd_ptr_wab_gray;

  wire [FIFO_PTR:0] rd_ptr_wab_gray_nxt;

  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_rd (
      .binary_value(rd_ptr_wab_nxt),
      .gray_value  (rd_ptr_wab_gray_nxt)
  );

  always @(posedge rdclk or negedge rstb_rdclk) begin : flop_rdclk

    if (!rstb_rdclk) begin

      rd_ptr_wab_gray <= 'd0;

    end else begin

      rd_ptr_wab_gray <= rd_ptr_wab_gray_nxt;

    end

  end : flop_rdclk

  reg [FIFO_PTR:0] rd_ptr_wab_gray_sync1;

  reg [FIFO_PTR:0] rd_ptr_wab_gray_sync2;

  always @(posedge wrclk or negedge rstb_wrclk) begin : rd_ptr_two_stage_synchronizer_wrclk

    if (!rstb_wrclk) begin

      rd_ptr_wab_gray_sync1 <= 'd0;
      rd_ptr_wab_gray_sync2 <= 'd0;

    end else begin

      rd_ptr_wab_gray_sync1 <= rd_ptr_wab_gray;
      rd_ptr_wab_gray_sync2 <= rd_ptr_wab_gray_sync1;

    end

  end : rd_ptr_two_stage_synchronizer_wrclk

  reg [FIFO_PTR:0] rd_ptr_wab_wrclk;  //this is read pointer on write clock domain 

  wire [FIFO_PTR:0] rd_ptr_wab_wrclk_nxt;  //this is wire output from gray to binary transition on write clock domain for read pointer.

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_rd (
      .gray_value  (rd_ptr_wab_gray_sync2),
      .binary_value(rd_ptr_wab_wrclk_nxt)
  );


  always @(posedge wrclk or negedge rstb_wrclk) begin : read_pointer_wrclk

    if (!rstb_wrclk) begin
      rd_ptr_wab_wrclk <= 'd0;
    end else begin
      rd_ptr_wab_wrclk <= rd_ptr_wab_wrclk_nxt;
    end

  end : read_pointer_wrclk

  // end read logic
  // ////////////////////////////////////////////////////////////////////////////////////////

  assign wr_ptr = wr_ptr_wab[FIFO_PTR-1:0];
  assign rd_ptr = rd_ptr_wab[FIFO_PTR-1:0];

  sram #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) sram_0 (
      .wrclk (wrclk),
      .wren  (write_en),
      .rden  (read_en),
      .rdclk (rdclk),
      .wrptr (wr_ptr),
      .rdptr (rd_ptr),
      .wrdata(write_data),
      .rddata(read_data)
  );


  // begin comparison
  // ////////////////////////////////////////////////////////////////////////////////////////


  assign fifo_full_nxt  = (wr_ptr_wab_nxt[FIFO_PTR] != rd_ptr_wab_wrclk_nxt[FIFO_PTR]) && (wr_ptr_wab_nxt[FIFO_PTR-1:0] == rd_ptr_wab_wrclk_nxt[FIFO_PTR-1:0]);

  assign room_avail_nxt = (wr_ptr_wab[FIFO_PTR] == rd_ptr_wab_wrclk[FIFO_PTR]) ? (FIFO_DEPTH - (wr_ptr_wab[FIFO_PTR-1:0] - rd_ptr_wab_wrclk[FIFO_PTR-1:0])) : (rd_ptr_wab_wrclk[FIFO_PTR-1:0] - wr_ptr_wab[FIFO_PTR-1:0]);

  assign fifo_empty_nxt = (rd_ptr_wab_nxt[FIFO_PTR:0] == wr_ptr_wab_rdclk_nxt[FIFO_PTR:0]);

  assign data_avail_nxt = (rd_ptr_wab[FIFO_PTR] == wr_ptr_wab_rdclk[FIFO_PTR]) ? (wr_ptr_wab_rdclk[FIFO_PTR-1:0] - rd_ptr_wab[FIFO_PTR-1:0]) : (FIFO_DEPTH -(rd_ptr_wab[FIFO_PTR-1:0] - wr_ptr_wab_rdclk[FIFO_PTR-1:0]));

  // son reseteados independientes

  always @(posedge wrclk or negedge rstb_wrclk) begin

    if (!rstb_wrclk) begin

      fifo_full  <= 1'b0;

      room_avail <= FIFO_DEPTH;

    end else begin

      fifo_full  <= fifo_full_nxt;

      room_avail <= room_avail_nxt;

    end

  end


  always @(posedge rdclk or negedge rstb_rdclk) begin

    if (!rstb_rdclk) begin

      fifo_empty <= 1'b1;

      data_avail <= 'd0;

    end else begin

      fifo_empty <= fifo_empty_nxt;

      data_avail <= data_avail_nxt;

    end

  end

  // end comparison
  // ////////////////////////////////////////////////////////////////////////////////////////


endmodule
