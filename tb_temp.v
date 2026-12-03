`timescale 1ns / 1ps

module tb_asynch_fifo;

  // Parameters
  localparam FIFO_PTR = 4;
  localparam FIFO_WIDTH = 32;
  localparam FIFO_DEPTH = 1 << FIFO_PTR;

  // Clock periods (Asynchronous: 100 MHz wrclk, 62.5 MHz rdclk)
  localparam real WRCLK_PERIOD = 10.0;
  localparam real RDCLK_PERIOD = 16.0;

  // DUT Signals
  logic                  wrclk;
  logic                  rstb_wrclk;
  logic                  write_en;
  logic [FIFO_WIDTH-1:0] write_data;
  logic                  snapshot_wrptr;
  logic                  rollback_wrptr;
  logic                  reset_wrptr;

  logic                  rdclk;
  logic                  rstb_rdclk;
  logic                  read_en;
  logic [FIFO_WIDTH-1:0] read_data;
  logic                  snapshot_rdptr;
  logic                  rollback_rdptr;
  logic                  reset_rdptr;

  logic                  fifo_full;
  logic                  fifo_empty;
  logic [    FIFO_PTR:0] room_avail;
  logic [    FIFO_PTR:0] data_avail;

  // Scoreboard & Tracking
  logic [FIFO_WIDTH-1:0] expected_queue    [$];
  int                    error_count = 0;
  int                    words_written = 0;
  int                    words_read = 0;

  // =========================================================================
  // DUT INSTANTIATION
  // =========================================================================
  asynch_fifo #(
      .FIFO_PTR  (FIFO_PTR),
      .FIFO_WIDTH(FIFO_WIDTH)
  ) dut (
      .wrclk         (wrclk),
      .rstb_wrclk    (rstb_wrclk),
      .write_en      (write_en),
      .write_data    (write_data),
      .snapshot_wrptr(snapshot_wrptr),
      .rollback_wrptr(rollback_wrptr),
      .reset_wrptr   (reset_wrptr),
      .rdclk         (rdclk),
      .rstb_rdclk    (rstb_rdclk),
      .read_en       (read_en),
      .read_data     (read_data),
      .snapshot_rdptr(snapshot_rdptr),
      .rollback_rdptr(rollback_rdptr),
      .reset_rdptr   (reset_rdptr),
      .fifo_full     (fifo_full),
      .fifo_empty    (fifo_empty),
      .room_avail    (room_avail),
      .data_avail    (data_avail)
  );

  // =========================================================================
  // CLOCK GENERATION
  // =========================================================================
  initial begin
    wrclk = 1'b0;
    forever #(WRCLK_PERIOD / 2.0) wrclk = ~wrclk;
  end

  initial begin
    rdclk = 1'b0;
    forever #(RDCLK_PERIOD / 2.0) rdclk = ~rdclk;
  end

  // =========================================================================
  // AUTOMATIC SCOREBOARD MONITOR (1-CYCLE SRAM READ LATENCY)
  // =========================================================================
  logic read_valid_d1;

  always @(posedge rdclk or negedge rstb_rdclk) begin
    if (!rstb_rdclk) begin
      read_valid_d1 <= 1'b0;
    end else begin
      read_valid_d1 <= (read_en && !fifo_empty);

      if (read_valid_d1) begin
        if (expected_queue.size() == 0) begin
          $error("[%0t] SCOREBOARD ERROR: Read 0x%08h when expected queue was empty!", $time,
                 read_data);
          error_count++;
        end else begin
          logic [FIFO_WIDTH-1:0] exp_val;
          exp_val = expected_queue.pop_front();
          if (read_data !== exp_val) begin
            $error("[%0t] DATA MISMATCH: Expected 0x%08h, Got 0x%08h", $time, exp_val, read_data);
            error_count++;
          end else begin
            words_read++;
          end
        end
      end
    end
  end

  // =========================================================================
  // HELPER TASKS
  // =========================================================================
  task automatic reset_dut();
    rstb_wrclk     = 1'b0;
    rstb_rdclk     = 1'b0;
    write_en       = 1'b0;
    write_data     = '0;
    snapshot_wrptr = 1'b0;
    rollback_wrptr = 1'b0;
    reset_wrptr    = 1'b0;
    read_en        = 1'b0;
    snapshot_rdptr = 1'b0;
    rollback_rdptr = 1'b0;
    reset_rdptr    = 1'b0;
    expected_queue.delete();

    repeat (5) @(posedge wrclk);
    repeat (5) @(posedge rdclk);
    rstb_wrclk = 1'b1;
    rstb_rdclk = 1'b1;
    repeat (3) @(posedge wrclk);
    repeat (3) @(posedge rdclk);
  endtask

  task automatic write_word(input logic [FIFO_WIDTH-1:0] data);
    @(posedge wrclk);
    #1;
    write_en   = 1'b1;
    write_data = data;
    if (!fifo_full) begin
      expected_queue.push_back(data);
      words_written++;
    end
    @(posedge wrclk);
    #1;
    write_en = 1'b0;
  endtask

  task automatic read_word();
    @(posedge rdclk);
    #1;
    read_en = 1'b1;
    @(posedge rdclk);
    #1;
    read_en = 1'b0;
  endtask

  // =========================================================================
  // MAIN TEST SEQUENCE
  // =========================================================================
  initial begin
    $dumpfile("asynch_fifo.vcd");
    $dumpvars(0, tb_asynch_fifo);

    $display("=== Starting Asynchronous FIFO Testbench ===");
    reset_dut();

    // -----------------------------------------------------------------------
    // TEST 1: Initial Reset State
    // -----------------------------------------------------------------------
    $display("[TEST 1] Checking post-reset flags...");
    if (fifo_empty !== 1'b1 || fifo_full !== 1'b0 || room_avail !== FIFO_DEPTH || data_avail !== 0) begin
      $error("[TEST 1 FAILED] Unexpected reset flags: empty=%b, full=%b, room=%0d, data=%0d",
             fifo_empty, fifo_full, room_avail, data_avail);
      error_count++;
    end

    // -----------------------------------------------------------------------
    // TEST 2: Fill FIFO to Full + Overflow Protection
    // -----------------------------------------------------------------------
    $display("[TEST 2] Filling FIFO to capacity (%0d words) + testing overflow guard...",
             FIFO_DEPTH);
    for (int i = 0; i < FIFO_DEPTH; i++) begin
      write_word(32'hA000_0000 + i);
    end

    @(posedge wrclk);
    #1;
    if (fifo_full !== 1'b1 || room_avail !== 0) begin
      $error("[TEST 2 FAILED] Expected fifo_full=1 and room_avail=0, got full=%b, room=%0d",
             fifo_full, room_avail);
      error_count++;
    end

    // Extra writes while full (must be ignored)
    write_word(32'hDEAD_BEEF);
    write_word(32'hDEAD_CAFE);

    repeat (4) @(posedge rdclk);
    if (fifo_empty !== 1'b0 || data_avail !== FIFO_DEPTH) begin
      $error("[TEST 2 FAILED] Read domain count mismatch: empty=%b, data_avail=%0d", fifo_empty,
             data_avail);
      error_count++;
    end

    // -----------------------------------------------------------------------
    // TEST 3: Drain FIFO to Empty + Underflow Protection
    // -----------------------------------------------------------------------
    $display("[TEST 3] Draining FIFO completely + testing underflow guard...");
    for (int i = 0; i < FIFO_DEPTH; i++) begin
      read_word();
    end

    @(posedge rdclk);
    #1;
    if (fifo_empty !== 1'b1 || data_avail !== 0) begin
      $error("[TEST 3 FAILED] Expected fifo_empty=1 and data_avail=0, got empty=%b, data=%0d",
             fifo_empty, data_avail);
      error_count++;
    end

    // Extra reads while empty (must be ignored)
    read_word();
    read_word();

    // -----------------------------------------------------------------------
    // TEST 4: Concurrent Random Read/Write Across Multiple Wrap-Arounds
    // -----------------------------------------------------------------------
    $display("[TEST 4] Running 100-word concurrent read/write stress test...");
    begin
      int test4_target_reads;
      test4_target_reads = words_read + 100;

      fork
        begin : writer_thread
          int written_in_test4 = 0;
          while (written_in_test4 < 100) begin
            @(posedge wrclk);
            #1;
            if (!fifo_full && ($urandom_range(0, 1) == 1)) begin
              write_en   = 1'b1;
              write_data = 32'h1000_0000 + written_in_test4;
              expected_queue.push_back(write_data);
              words_written++;
              written_in_test4++;
            end else begin
              write_en = 1'b0;
            end
          end
          @(posedge wrclk);
          #1;
          write_en = 1'b0;
        end

        begin : reader_thread
          repeat (5) @(posedge rdclk);
          while (words_read < test4_target_reads) begin
            @(posedge rdclk);
            #1;
            if (!fifo_empty && ($urandom_range(0, 1) == 1)) begin
              read_en = 1'b1;
            end else begin
              read_en = 1'b0;
            end
          end
          @(posedge rdclk);
          #1;
          read_en = 1'b0;
        end
      join
    end

    repeat (5) @(posedge rdclk);

    // -----------------------------------------------------------------------
    // TEST 5: Read Snapshot & Rollback Verification
    // -----------------------------------------------------------------------
    $display("[TEST 5] Testing read snapshot and rollback...");
    reset_dut();
    write_word(32'h1111_1111);
    write_word(32'h2222_2222);
    write_word(32'h3333_3333);
    repeat (4) @(posedge rdclk);

    // Read 1st word (0x1111_1111)
    read_word();

    // Snapshot read pointer at 2nd word (0x2222_2222)
    @(posedge rdclk);
    #1;
    snapshot_rdptr = 1'b1;
    @(posedge rdclk);
    #1;
    snapshot_rdptr = 1'b0;

    // Read 2nd and 3rd words
    read_word();
    read_word();
    @(posedge rdclk);
    #1;

    // Rollback read pointer to re-read 0x2222_2222 and 0x3333_3333
    expected_queue.push_back(32'h2222_2222);
    expected_queue.push_back(32'h3333_3333);

    @(posedge rdclk);
    #1;
    rollback_rdptr = 1'b1;
    @(posedge rdclk);
    #1;
    rollback_rdptr = 1'b0;
    repeat (4) @(posedge rdclk);

    read_word();
    read_word();
    repeat (3) @(posedge rdclk);

    // -----------------------------------------------------------------------
    // TEST 6: Write Snapshot & Rollback Verification
    // -----------------------------------------------------------------------
    $display("[TEST 6] Testing write snapshot and rollback...");
    reset_dut();
    write_word(32'hAAAA_0001);
    // Snapshot write pointer after 1st word
    @(posedge wrclk);
    #1;
    snapshot_wrptr = 1'b1;
    @(posedge wrclk);
    #1;
    snapshot_wrptr = 1'b0;
    // Write 2 words that will be discarded on rollback
    @(posedge wrclk);
    #1;
    write_en   = 1'b1;
    write_data = 32'hBAD0_0001;
    @(posedge wrclk);
    #1;
    write_data = 32'hBAD0_0002;
    @(posedge wrclk);
    #1;
    write_en = 1'b0;
    // Rollback write pointer and overwrite with valid data
    @(posedge wrclk);
    #1;
    rollback_wrptr = 1'b1;
    @(posedge wrclk);
    #1;
    rollback_wrptr = 1'b0;
    write_word(32'hBBBB_0002);
    repeat (4) @(posedge rdclk);
    // Read out the 2 valid words (0xAAAA_0001 and 0xBBBB_0002)
    read_word();
    read_word();
    repeat (3) @(posedge rdclk);
    // -----------------------------------------------------------------------
    // TEST 7: Synchronous Pointer Resets
    // -----------------------------------------------------------------------
    $display("[TEST 7] Testing synchronous pointer resets...");
    @(posedge wrclk);
    #1;
    reset_wrptr = 1'b1;
    @(posedge wrclk);
    #1;
    reset_wrptr = 1'b0;
    @(posedge rdclk);
    #1;
    reset_rdptr = 1'b1;
    @(posedge rdclk);
    #1;
    reset_rdptr = 1'b0;
    repeat (4) @(posedge wrclk);
    repeat (4) @(posedge rdclk);
    if (fifo_empty !== 1'b1 || fifo_full !== 1'b0 || room_avail !== FIFO_DEPTH || data_avail !== 0) begin
      $error("[TEST 7 FAILED] Flags did not return to empty/full-room after pointer reset!");
      error_count++;
    end
    // -----------------------------------------------------------------------
    // FINAL SUMMARY
    // -----------------------------------------------------------------------
    $display("=============================================");
    $display("Total Words Written : %0d", words_written);
    $display("Total Words Read    : %0d", words_read);
    $display("Total Errors        : %0d", error_count);
    if (error_count == 0 && expected_queue.size() == 0) begin
      $display("STATUS: ALL TESTS PASSED!");
    end else begin
      $display("STATUS: TESTBENCH FAILED!");
    end
    $display("=============================================");
    $finish;
  end
endmodule
