`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
//
// Create Date:   04/02/2020 08:11:41 PM
// Modified Date: 2025
// Design Name:
// Module Name:   tb
// Target Devices:
// Tool Versions: Xilinx Vivado 2025.1 (xsim)
//
// Description:
//   Batch testbench - runs the image-processing DUT on every BMP image listed
//   in "filelist.txt" and writes each result to the paired output path also
//   listed in that file.
//
//   filelist.txt format (one path per line, alternating input / output):
//       /abs/path/to/images/photo1.bmp
//       /abs/path/to/output/out_photo1.bmp
//       /abs/path/to/images/photo2.bmp
//       /abs/path/to/output/out_photo2.bmp
//
//   Generate filelist.txt automatically with the companion script:
//       vivado -mode batch -source run_batch.tcl -tclargs <img_folder> <out_folder>
//
// Revision:
//   Revision 0.01 - File Created
//   Revision 0.02 - Multi-image batch support (Vivado 2025.1 / SystemVerilog)
//
// Notes:
//   * SystemVerilog features used: string type, automatic task, return.
//     All are fully supported by Vivado 2025.1 xsim.
//   * The imageProcessTop DUT instantiation is UNCHANGED from Rev 0.01.
//
//////////////////////////////////////////////////////////////////////////////////

`define headerSize 1080
`define imageSize  (512 * 512)

module tb ();

    // ── Signal declarations (unchanged from original) ─────────────────────────
    reg         clk;
    reg         reset;
    reg  [7:0]  imgData;
    integer     file, file1, i;
    reg         imgDataValid;
    integer     sentSize;
    wire        intr;
    wire [7:0]  outData;
    wire        outDataValid;
    integer     receivedData;

    // ── Batch-control registers ───────────────────────────────────────────────
    // capturing : gates the output-write always block.
    //             Kept LOW between images so the block never writes to a
    //             closed / uninitialised file handle.
    // image_done: set HIGH by the always block once all pixels are received.
    //             The task waits on this flag before returning to the loop.
    reg         capturing;
    reg         image_done;

    // ─────────────────────────────────────────────────────────────────────────
    // Clock generation (unchanged from original)
    // ─────────────────────────────────────────────────────────────────────────
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ─────────────────────────────────────────────────────────────────────────
    // Output-pixel capture (replaces the original always block)
    //
    // Guarded by 'capturing' so it is silent while no image is in flight.
    // Closes the output file and asserts image_done when imageSize pixels
    // have been received - the task then unblocks and the loop continues.
    // ─────────────────────────────────────────────────────────────────────────
    always @(posedge clk) begin
        if (capturing) begin
            if (outDataValid) begin
                $fwrite(file1, "%c", outData);
                receivedData = receivedData + 1;
            end
            if (receivedData == `imageSize) begin
                $fclose(file1);
                capturing  = 1'b0;
                image_done = 1'b1;
            end
        end
    end

    // ─────────────────────────────────────────────────────────────────────────
    // Task: drive one BMP image through the DUT
    //
    //   in_path  - absolute path to the source .bmp file
    //   out_path - absolute path for the output .bmp file
    //
    // The stimulus sequence is identical to the original single-image code.
    // Changes versus Rev 0.01:
    //   • Paths are task parameters instead of string literals.
    //   • All state variables are reset at entry so the task is re-entrant.
    //   • $finish is gone; image_done signals completion to the batch loop.
    //   • Error paths call return (skip image) instead of stopping simulation.
    // ─────────────────────────────────────────────────────────────────────────
    task automatic run_image (
        input string in_path,
        input string out_path
    );

        // ── Reset per-image state ────────────────────────────────────────────
        sentSize     = 0;
        imgDataValid = 0;
        receivedData = 0;
        image_done   = 1'b0;
        capturing    = 1'b0;

        // ── Apply and release DUT reset ──────────────────────────────────────
        reset = 1'b0;
        #100;
        reset = 1'b1;
        #100;

        // ── Open input file ──────────────────────────────────────────────────
        file = $fopen(in_path, "rb");
        if (file == 0) begin
            $display("[TB ERROR] Cannot open input file: %s  - skipping.", in_path);
            return;
        end

        // ── Open output file ─────────────────────────────────────────────────
        file1 = $fopen(out_path, "wb");
        if (file1 == 0) begin
            $display("[TB ERROR] Cannot open output file: %s  - skipping.", out_path);
            $fclose(file);
            return;
        end

        $display("[TB] Input   : %s", in_path);
        $display("[TB] Output  : %s", out_path);

        // ── Copy BMP header verbatim (unchanged) ─────────────────────────────
        for (i = 0; i < `headerSize; i = i + 1) begin
            $fscanf(file,  "%c", imgData);
            $fwrite(file1, "%c", imgData);
        end

        // ── Enable output capture before any pixel is clocked in ─────────────
        capturing = 1'b1;

        // ── Prime the pipeline: send first 4 rows (unchanged) ────────────────
        for (i = 0; i < 4*512; i = i + 1) begin
            @(posedge clk);
            $fscanf(file, "%c", imgData);
            imgDataValid <= 1'b1;
        end
        sentSize = 4 * 512;
        @(posedge clk);
        imgDataValid <= 1'b0;

        // ── Stream remaining rows, one row per interrupt (unchanged) ─────────
        while (sentSize < `imageSize) begin
            @(posedge intr);
            for (i = 0; i < 512; i = i + 1) begin
                @(posedge clk);
                $fscanf(file, "%c", imgData);
                imgDataValid <= 1'b1;
            end
            @(posedge clk);
            imgDataValid <= 1'b0;
            sentSize = sentSize + 512;
        end
        @(posedge clk);
        imgDataValid <= 1'b0;

        // ── Flush: two zero-padded rows (unchanged) ───────────────────────────
        @(posedge intr);
        for (i = 0; i < 512; i = i + 1) begin
            @(posedge clk);
            imgData      <= 8'd0;
            imgDataValid <= 1'b1;
        end
        @(posedge clk);
        imgDataValid <= 1'b0;

        @(posedge intr);
        for (i = 0; i < 512; i = i + 1) begin
            @(posedge clk);
            imgData      <= 8'd0;
            imgDataValid <= 1'b1;
        end
        @(posedge clk);
        imgDataValid <= 1'b0;

        // ── Close the input file ─────────────────────────────────────────────
        $fclose(file);

        // ── Block until the always block has received all output pixels ───────
        // image_done is set by the always block when receivedData == imageSize.
        wait (image_done == 1'b1);

        $display("[TB] Done    : %0d pixels written.", receivedData);
        $display("-------------------------------------------------------");

    endtask // run_image


    // ─────────────────────────────────────────────────────────────────────────
    // Main initial block - reads filelist.txt and drives the batch loop
    // ─────────────────────────────────────────────────────────────────────────
    integer list_fh;        // file handle for filelist.txt
    integer scan_ret;       // $fscanf return value  (1 = token read, -1 = EOF)
    string  in_path;        // current input  path token
    string  out_path;       // current output path token
    integer img_count;      // number of images processed

    initial begin

        // Initialise batch flags
        capturing  = 1'b0;
        image_done = 1'b0;
        img_count  = 0;

        // ── Open the file list ───────────────────────────────────────────────
        list_fh = $fopen("filelist.txt", "r");
        if (list_fh == 0) begin
            $display("[TB ERROR] Cannot open filelist.txt.");
            $display("           Run run_batch.tcl to generate it first.");
            $finish;
        end

        $display("=======================================================");
        $display("[TB] Batch simulation started.");
        $display("=======================================================");

        // ── Read pairs of lines: input path, output path ─────────────────────
        // $fscanf with " %s" skips all whitespace (newlines, CR, spaces) and
        // reads the next token - handles both Windows (CRLF) and Unix (LF).
        scan_ret = $fscanf(list_fh, " %s", in_path);

        while (scan_ret == 1) begin

            // Read the paired output path on the next line
            scan_ret = $fscanf(list_fh, " %s", out_path);
            if (scan_ret != 1) begin
                $display("[TB ERROR] filelist.txt has an odd number of entries.");
                $display("           Each input path must be paired with an output path.");
                $fclose(list_fh);
                $finish;
            end

            // Drive this image through the DUT
            run_image(in_path, out_path);
            img_count = img_count + 1;

            // Advance to the next input path
            scan_ret = $fscanf(list_fh, " %s", in_path);
        end

        $fclose(list_fh);

        $display("=======================================================");
        $display("[TB] Batch complete. %0d image(s) processed.", img_count);
        $display("=======================================================");
        $finish;

    end // initial


    // ─────────────────────────────────────────────────────────────────────────
    // DUT instantiation - UNCHANGED from original testbench (Rev 0.01)
    // ─────────────────────────────────────────────────────────────────────────
    imageProcessTop dut (
        .axi_clk      (clk),
        .axi_reset_n  (reset),
        // slave interface
        .i_data_valid (imgDataValid),
        .i_data       (imgData),
        .o_data_ready (),
        // master interface
        .o_data_valid (outDataValid),
        .o_data       (outData),
        .i_data_ready (1'b1),
        // interrupt
        .o_intr       (intr)
    );

endmodule
