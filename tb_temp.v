`timescale 1ns / 1ps

module tb_synch_fifo;

  // Parameters
  localparam FIFO_PTR   = 4;
  localparam FIFO_WIDTH = 32;
  localparam FIFO_DEPTH = 1 << FIFO_PTR;
  localparam CLK_PERIOD = 10;

  // DUT Signals
  reg                      fifo_clk;
  reg                      rstb;
  reg                      fifo_wren;
  reg     [FIFO_WIDTH-1:0] fifo_wrdata;
  reg                      fifo_rden;
  wire    [FIFO_WIDTH-1:0] fifo_rddata;
  wire                     fifo_full;
  wire                     fifo_empty;
  wire    [    FIFO_PTR:0] fifo_room_avail;
  wire    [    FIFO_PTR:0] fifo_data_avail;

  // Scoreboard / Golden Reference Queue
  reg     [FIFO_WIDTH-1:0] ref_queue       [0:1023];
  integer                  ref_wr_idx;
  integer                  ref_rd_idx;
  integer                  ref_count;

  // Tracking 1-cycle SRAM read latency
  reg                      check_rd_valid;
  reg     [FIFO_WIDTH-1:0] expected_rddata;
  integer                  errors;
  integer                  i;

  // Instantiate DUT
  synch_fifo #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) dut (
      .fifo_clk       (fifo_clk),
      .rstb           (rstb),
      .fifo_wren      (fifo_wren),
      .fifo_wrdata    (fifo_wrdata),
      .fifo_rden      (fifo_rden),
      .fifo_rddata    (fifo_rddata),
      .fifo_full      (fifo_full),
      .fifo_empty     (fifo_empty),
      .fifo_room_avail(fifo_room_avail),
      .fifo_data_avail(fifo_data_avail)
  );

  // Clock Generation
  initial fifo_clk = 1'b0;
  always #(CLK_PERIOD / 2) fifo_clk = ~fifo_clk;

  // -------------------------------------------------------------------------
  // Self-Checking Monitor & Golden Reference Model
  // -------------------------------------------------------------------------
  always @(posedge fifo_clk or negedge rstb) begin
    if (!rstb) begin
      ref_wr_idx      <= 0;
      ref_rd_idx      <= 0;
      ref_count       <= 0;
      check_rd_valid  <= 1'b0;
      expected_rddata <= 'd0;
    end else begin
      // 1. Check data from a read issued on the PREVIOUS clock cycle (1-cycle latency)
      if (check_rd_valid) begin
        if (fifo_rddata !== expected_rddata) begin
          $display("[ERROR] Time %0t: Data mismatch! Expected 0x%08h, Got 0x%08h", $time,
                   expected_rddata, fifo_rddata);
          errors = errors + 1;
        end
      end

      // 2. Model accepted writes (only when not full)
      if (fifo_wren && !fifo_full) begin
        ref_queue[ref_wr_idx] = fifo_wrdata;
        ref_wr_idx = ref_wr_idx + 1;
        ref_count = ref_count + 1;
      end

      // 3. Model accepted reads (only when not empty)
      if (fifo_rden && !fifo_empty) begin
        expected_rddata <= ref_queue[ref_rd_idx];
        ref_rd_idx = ref_rd_idx + 1;
        ref_count  = ref_count - 1;
        check_rd_valid <= 1'b1;
      end else begin
        check_rd_valid <= 1'b0;
      end
    end
  end

  // Flag & Availability Checker (checked just before each rising edge)
  always @(negedge fifo_clk) begin
    if (rstb) begin
      if (fifo_data_avail !== ref_count) begin
        $display("[ERROR] Time %0t: fifo_data_avail mismatch! Expected %0d, Got %0d", $time,
                 ref_count, fifo_data_avail);
        errors = errors + 1;
      end
      if (fifo_room_avail !== (FIFO_DEPTH - ref_count)) begin
        $display("[ERROR] Time %0t: fifo_room_avail mismatch! Expected %0d, Got %0d", $time,
                 (FIFO_DEPTH - ref_count), fifo_room_avail);
        errors = errors + 1;
      end
      if (fifo_full !== (ref_count == FIFO_DEPTH)) begin
        $display("[ERROR] Time %0t: fifo_full mismatch! Expected %0b, Got %0b", $time,
                 (ref_count == FIFO_DEPTH), fifo_full);
        errors = errors + 1;
      end
      if (fifo_empty !== (ref_count == 0)) begin
        $display("[ERROR] Time %0t: fifo_empty mismatch! Expected %0b, Got %0b", $time,
                 (ref_count == 0), fifo_empty);
        errors = errors + 1;
      end
    end
  end

  // -------------------------------------------------------------------------
  // Main Stimulus Sequence
  // -------------------------------------------------------------------------
  initial begin
    // Waveform dump (compatible with Icarus Verilog, Verilator, VCS, etc.)
    $dumpfile("synch_fifo_tb.vcd");
    $dumpvars(0, tb_synch_fifo);

    errors      = 0;
    rstb        = 1'b0;
    fifo_wren   = 1'b0;
    fifo_rden   = 1'b0;
    fifo_wrdata = 'd0;

    // 1. Apply Reset
    repeat (3) @(posedge fifo_clk);
    #1 rstb = 1'b1;
    @(posedge fifo_clk);
    $display("--- Test 1: Reset Verified ---");

    // 2. Fill FIFO completely
    for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = 1'b1;
      fifo_wrdata = 32'hA000_0000 + i;
    end
    @(negedge fifo_clk);
    fifo_wren = 1'b0;

    // Attempt overflow write while full (should be ignored)
    @(negedge fifo_clk);
    fifo_wren   = 1'b1;
    fifo_wrdata = 32'hDEAD_BEEF;
    @(negedge fifo_clk);
    fifo_wren = 1'b0;
    $display("--- Test 2: Fill to Full & Overflow Protection Verified ---");

    // 3. Drain FIFO completely
    for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_rden = 1'b1;
    end
    @(negedge fifo_clk);
    fifo_rden = 1'b0;

    // Attempt underflow read while empty (should be ignored)
    @(negedge fifo_clk);
    fifo_rden = 1'b1;
    @(negedge fifo_clk);
    fifo_rden = 1'b0;
    @(posedge fifo_clk);
    $display("--- Test 3: Drain to Empty & Underflow Protection Verified ---");

    // 4. Simultaneous Read/Write & Pointer Wrap-Around
    // Pre-fill 8 entries
    for (i = 0; i < 8; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = 1'b1;
      fifo_wrdata = 32'hB000_0000 + i;
    end
    // Perform 32 simultaneous read/writes (forces multiple pointer wraps)
    for (i = 8; i < 40; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = 1'b1;
      fifo_rden   = 1'b1;
      fifo_wrdata = 32'hB000_0000 + i;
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

    // 5. Randomized Stress Test (200 cycles)
    for (i = 0; i < 200; i = i + 1) begin
      @(negedge fifo_clk);
      fifo_wren   = ($random % 2) ? 1'b1 : 1'b0;
      fifo_rden   = ($random % 2) ? 1'b1 : 1'b0;
      fifo_wrdata = $random;
    end
    @(negedge fifo_clk);
    fifo_wren = 1'b0;
    fifo_rden = 1'b0;

    // Drain any remaining items from random test
    while (!fifo_empty) begin
      @(negedge fifo_clk);
      fifo_rden = 1'b1;
    end
    @(negedge fifo_clk);
    fifo_rden = 1'b0;
    repeat (2) @(posedge fifo_clk);
    $display("--- Test 5: Randomized Stress Test Verified ---");

    // Final Summary
    if (errors == 0) begin
      $display("=========================================");
      $display("   ALL TESTS PASSED WITH 0 ERRORS!       ");
      $display("=========================================");
    end else begin
      $display("=========================================");
      $display("   TEST FAILED WITH %0d ERRORS!          ", errors);
      $display("=========================================");
    end

    $finish;
  end

endmodule
