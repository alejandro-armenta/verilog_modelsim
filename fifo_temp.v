module asynch_fifo #(
    parameter FIFO_PTR   = 4,
    parameter FIFO_WIDTH = 32
) (
    input wire wrclk,  // Write clock
    input wire rstb_wrclk,  // Active-low async reset (write domain)
    input wire write_en,  // Write enable
    input wire [FIFO_WIDTH-1:0] write_data,  // Write data input
    input wire snapshot_wrptr,  // Save current write pointer
    input wire rollback_wrptr,  // Restore saved write pointer (CDC hazard if active)
    input wire reset_wrptr,  // Sync reset write pointer (CDC hazard if active)

    input wire rdclk,  // Read clock
    input wire rstb_rdclk,  // Active-low async reset (read domain)
    input wire read_en,  // Read enable
    output wire [FIFO_WIDTH-1:0] read_data,  // Read data output
    input wire snapshot_rdptr,  // Save current read pointer
    input wire rollback_rdptr,  // Restore saved read pointer (CDC hazard if active)
    input wire reset_rdptr,  // Sync reset read pointer (CDC hazard if active)

    output reg              fifo_full,   // FIFO full flag
    output reg              fifo_empty,  // FIFO empty flag
    output reg [FIFO_PTR:0] room_avail,  // Number of free slots
    output reg [FIFO_PTR:0] data_avail   // Number of occupied slots
);

  localparam FIFO_DEPTH             = 1 << FIFO_PTR;
  localparam FIFO_TWICEDEPTH_MINUS1 = (2 * FIFO_DEPTH) - 1;

  // Safe write/read qualifiers to prevent overflow and underflow
  wire safe_write_en = write_en && !fifo_full;
  wire safe_read_en = read_en && !fifo_empty;

  // =========================================================================
  // WRITE DOMAIN LOGIC
  // =========================================================================
  reg [FIFO_PTR:0] wr_ptr_wab, wr_ptr_wab_nxt;
  reg  [  FIFO_PTR:0] wr_ptr_snapshot_value;
  wire [  FIFO_PTR:0] wr_ptr_snapshot_value_nxt;
  wire [FIFO_PTR-1:0] wr_ptr;

  assign wr_ptr_snapshot_value_nxt = snapshot_wrptr ? wr_ptr_wab : wr_ptr_snapshot_value;

  always @(*) begin
    wr_ptr_wab_nxt = wr_ptr_wab;

    if (reset_wrptr) wr_ptr_wab_nxt = 'd0;
    else if (rollback_wrptr) wr_ptr_wab_nxt = wr_ptr_snapshot_value;
    else if (safe_write_en && (wr_ptr_wab == FIFO_TWICEDEPTH_MINUS1)) wr_ptr_wab_nxt = 'd0;
    else if (safe_write_en) wr_ptr_wab_nxt = wr_ptr_wab + 1'b1;
  end

  always @(posedge wrclk or negedge rstb_wrclk) begin
    if (!rstb_wrclk) begin
      wr_ptr_wab            <= 'd0;
      wr_ptr_snapshot_value <= 'd0;
    end else begin
      wr_ptr_wab            <= wr_ptr_wab_nxt;
      wr_ptr_snapshot_value <= wr_ptr_snapshot_value_nxt;
    end
  end

  // Binary to Gray conversion (Write Pointer)
  reg  [FIFO_PTR:0] wr_ptr_wab_gray;
  wire [FIFO_PTR:0] wr_ptr_wab_gray_nxt;

  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_wr (
      .binary_value(wr_ptr_wab_nxt),
      .gray_value  (wr_ptr_wab_gray_nxt)
  );

  always @(posedge wrclk or negedge rstb_wrclk) begin : flop_wrclk
    if (!rstb_wrclk) wr_ptr_wab_gray <= 'd0;
    else wr_ptr_wab_gray <= wr_ptr_wab_gray_nxt;
  end : flop_wrclk

  // 2-Stage Synchronizer (Write Pointer -> Read Clock Domain)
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

  // Gray to Binary conversion (Used directly as wire to save 1 cycle of latency)
  wire [FIFO_PTR:0] wr_ptr_wab_rdclk_sync;

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_wr (
      .gray_value  (wr_ptr_wab_gray_sync2),
      .binary_value(wr_ptr_wab_rdclk_sync)
  );

  // =========================================================================
  // READ DOMAIN LOGIC
  // =========================================================================
  reg [FIFO_PTR:0] rd_ptr_wab, rd_ptr_wab_nxt;
  reg  [  FIFO_PTR:0] rd_ptr_snapshot_value;
  wire [  FIFO_PTR:0] rd_ptr_snapshot_value_nxt;
  wire [FIFO_PTR-1:0] rd_ptr;

  assign rd_ptr_snapshot_value_nxt = snapshot_rdptr ? rd_ptr_wab : rd_ptr_snapshot_value;

  always @(*) begin
    rd_ptr_wab_nxt = rd_ptr_wab;

    if (reset_rdptr) rd_ptr_wab_nxt = 'd0;
    else if (rollback_rdptr) rd_ptr_wab_nxt = rd_ptr_snapshot_value;
    else if (safe_read_en && (rd_ptr_wab == FIFO_TWICEDEPTH_MINUS1)) rd_ptr_wab_nxt = 'd0;
    else if (safe_read_en) rd_ptr_wab_nxt = rd_ptr_wab + 1'b1;
  end

  always @(posedge rdclk or negedge rstb_rdclk) begin
    if (!rstb_rdclk) begin
      rd_ptr_wab            <= 'd0;
      rd_ptr_snapshot_value <= 'd0;
    end else begin
      rd_ptr_wab            <= rd_ptr_wab_nxt;
      rd_ptr_snapshot_value <= rd_ptr_snapshot_value_nxt;
    end
  end

  // Binary to Gray conversion (Read Pointer)
  reg  [FIFO_PTR:0] rd_ptr_wab_gray;
  wire [FIFO_PTR:0] rd_ptr_wab_gray_nxt;

  binary_to_gray #(
      .PTR(FIFO_PTR)
  ) binary_to_gray_rd (
      .binary_value(rd_ptr_wab_nxt),
      .gray_value  (rd_ptr_wab_gray_nxt)
  );

  always @(posedge rdclk or negedge rstb_rdclk) begin : flop_rdclk
    if (!rstb_rdclk) rd_ptr_wab_gray <= 'd0;
    else rd_ptr_wab_gray <= rd_ptr_wab_gray_nxt;
  end : flop_rdclk

  // 2-Stage Synchronizer (Read Pointer -> Write Clock Domain)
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

  // Gray to Binary conversion (Used directly as wire to save 1 cycle of latency)
  wire [FIFO_PTR:0] rd_ptr_wab_wrclk_sync;

  gray_to_binary #(
      .PTR(FIFO_PTR)
  ) gray_to_binary_rd (
      .gray_value  (rd_ptr_wab_gray_sync2),
      .binary_value(rd_ptr_wab_wrclk_sync)
  );

  // =========================================================================
  // SRAM INSTANTIATION
  // =========================================================================
  assign wr_ptr = wr_ptr_wab[FIFO_PTR-1:0];
  assign rd_ptr = rd_ptr_wab[FIFO_PTR-1:0];

  sram #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) sram_0 (
      .wrclk (wrclk),
      .wren  (safe_write_en),  // Gated with !fifo_full
      .rden  (safe_read_en),   // Gated with !fifo_empty
      .rdclk (rdclk),
      .wrptr (wr_ptr),
      .rdptr (rd_ptr),
      .wrdata(write_data),
      .rddata(read_data)
  );

  // =========================================================================
  // STATUS FLAGS & AVAILABILITY CALCULATIONS
  // =========================================================================
  wire              fifo_full_nxt;
  wire [FIFO_PTR:0] room_avail_nxt;
  wire              fifo_empty_nxt;
  wire [FIFO_PTR:0] data_avail_nxt;

  // Write domain status (using _nxt pointer so room_avail aligns with fifo_full)
  assign fifo_full_nxt  = (wr_ptr_wab_nxt[FIFO_PTR] != rd_ptr_wab_wrclk_sync[FIFO_PTR]) &&
                          (wr_ptr_wab_nxt[FIFO_PTR-1:0] == rd_ptr_wab_wrclk_sync[FIFO_PTR-1:0]);

  assign room_avail_nxt = FIFO_DEPTH[FIFO_PTR:0] - (wr_ptr_wab_nxt - rd_ptr_wab_wrclk_sync);

  // Read domain status (using _nxt pointer so data_avail aligns with fifo_empty)
  assign fifo_empty_nxt = (rd_ptr_wab_nxt == wr_ptr_wab_rdclk_sync);

  assign data_avail_nxt = wr_ptr_wab_rdclk_sync - rd_ptr_wab_nxt;

  always @(posedge wrclk or negedge rstb_wrclk) begin
    if (!rstb_wrclk) begin
      fifo_full  <= 1'b0;
      room_avail <= FIFO_DEPTH[FIFO_PTR:0];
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

endmodule
