module synch_fifo #(
    parameter FIFO_WIDTH = 32,
    parameter FIFO_DEPTH = 16,
    parameter FIFO_PTR = $clog2(
        FIFO_DEPTH
    )  // Automatically calculates pointer width (4 for depth 16)
) (
    input                       fifo_clk,
    input                       rstb,
    input                       fifo_wren,
    input      [FIFO_WIDTH-1:0] fifo_wrdata,
    input                       fifo_rden,
    output     [FIFO_WIDTH-1:0] fifo_rddata,
    output reg                  fifo_full,
    output reg                  fifo_empty,
    output reg [    FIFO_PTR:0] fifo_room_avail,
    output     [    FIFO_PTR:0] fifo_data_avail
);

  localparam FIFO_DEPTH_MINUS1 = FIFO_DEPTH - 1;

  // Internal pointers and counters
  reg [FIFO_PTR-1:0] wr_ptr, wr_ptr_nxt;
  reg [FIFO_PTR-1:0] rd_ptr, rd_ptr_nxt;
  reg [FIFO_PTR:0] num_entries, num_entries_nxt;

  // Next-state flag signals
  wire              fifo_full_nxt;
  wire              fifo_empty_nxt;
  wire [FIFO_PTR:0] fifo_room_avail_nxt;

  // Overflow and underflow protection
  // Allows simultaneous read/write when full; blocks write if full and not reading
  wire              safe_wren = fifo_wren && (!fifo_full || fifo_rden);
  wire              safe_rden = fifo_rden && !fifo_empty;

  // Write pointer next-state logic
  always @(*) begin
    wr_ptr_nxt = wr_ptr;
    if (safe_wren) begin
      if (wr_ptr == FIFO_DEPTH_MINUS1[FIFO_PTR-1:0]) wr_ptr_nxt = {FIFO_PTR{1'b0}};
      else wr_ptr_nxt = wr_ptr + 1'b1;
    end
  end

  // Read pointer next-state logic (circular buffer)
  always @(*) begin
    rd_ptr_nxt = rd_ptr;
    if (safe_rden) begin
      if (rd_ptr == FIFO_DEPTH_MINUS1[FIFO_PTR-1:0]) rd_ptr_nxt = {FIFO_PTR{1'b0}};
      else rd_ptr_nxt = rd_ptr + 1'b1;
    end
  end

  // Entry counter next-state logic
  always @(*) begin
    num_entries_nxt = num_entries;
    if (safe_wren && safe_rden) num_entries_nxt = num_entries;
    else if (safe_wren) num_entries_nxt = num_entries + 1'b1;
    else if (safe_rden) num_entries_nxt = num_entries - 1'b1;
  end

  // Combinational flag calculations
  assign fifo_full_nxt       = (num_entries_nxt == FIFO_DEPTH[FIFO_PTR:0]);
  assign fifo_empty_nxt      = (num_entries_nxt == {(FIFO_PTR + 1) {1'b0}});
  assign fifo_room_avail_nxt = FIFO_DEPTH[FIFO_PTR:0] - num_entries_nxt;

  // Sequential state updates
  always @(posedge fifo_clk or negedge rstb) begin
    if (!rstb) begin
      num_entries     <= {(FIFO_PTR + 1) {1'b0}};
      wr_ptr          <= {FIFO_PTR{1'b0}};
      rd_ptr          <= {FIFO_PTR{1'b0}};
      fifo_full       <= 1'b0;
      fifo_empty      <= 1'b1;
      fifo_room_avail <= FIFO_DEPTH[FIFO_PTR:0];
    end else begin
      wr_ptr          <= wr_ptr_nxt;
      rd_ptr          <= rd_ptr_nxt;
      num_entries     <= num_entries_nxt;
      fifo_full       <= fifo_full_nxt;
      fifo_empty      <= fifo_empty_nxt;
      fifo_room_avail <= fifo_room_avail_nxt;
    end
  end

  assign fifo_data_avail = num_entries;

  // SRAM instantiation using gated safe enables
  sram #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) sram_0 (
      .wrclk (fifo_clk),
      .wren  (safe_wren),
      .rden  (safe_rden),
      .rdclk (fifo_clk),
      .wrptr (wr_ptr),
      .rdptr (rd_ptr),
      .wrdata(fifo_wrdata),
      .rddata(fifo_rddata)
  );

endmodule
