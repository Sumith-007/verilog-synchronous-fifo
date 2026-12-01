
`timescale 1ns/1ps

module synchronous_fifo_tb;

    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [7:0] data_in;

    wire [7:0] data_out;
    wire full;
    wire empty;

    integer errors = 0;

    reg [7:0] held_data;
    reg [3:0] wr_ptr_before;
    reg [3:0] rd_ptr_before;

    // DUT
    synchronous_fifo dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Write task
    task write_item(input [7:0] value);
        begin
            @(negedge clk);
            wr_en = 1;
            rd_en = 0;
            data_in = value;

            @(negedge clk);
            wr_en = 0;
        end
    endtask

    // Read task
    task read_item(input [7:0] expected);
        begin
            @(negedge clk);
            wr_en = 0;
            rd_en = 1;

            @(posedge clk);
            #1;

            if (data_out === expected)
                $display("PASS: Read data = %h", data_out);
            else begin
                $display("FAIL: Expected %h, Got %h",
                         expected, data_out);
                errors = errors + 1;
            end

            @(negedge clk);
            rd_en = 0;
        end
    endtask

    // Main test sequence
    initial begin

        $dumpfile("fifo.vcd");
        $dumpvars(0, synchronous_fifo_tb);

        $monitor("Time=%0t | wr_en=%b | rd_en=%b | data_in=%h | data_out=%h | full=%b | empty=%b",
                 $time, wr_en, rd_en, data_in,
                 data_out, full, empty);

        // Initial values
        rst = 1;
        wr_en = 0;
        rd_en = 0;
        data_in = 0;

        // Reset
        @(posedge clk);
        #1;
        rst = 0;

        // ------------------------------------------------
        // TEST 1: Initial empty condition
        // ------------------------------------------------
        if (empty && !full)
            $display("PASS: FIFO starts EMPTY");
        else begin
            $display("FAIL: Initial status");
            errors = errors + 1;
        end

        // ------------------------------------------------
        // TEST 2: Basic write and read
        // ------------------------------------------------
        $display("\nTEST 2: BASIC WRITE AND READ");

        write_item(8'hA1);
        write_item(8'hB2);
        write_item(8'hC3);

        read_item(8'hA1);
        read_item(8'hB2);
        read_item(8'hC3);

        if (empty)
            $display("PASS: FIFO EMPTY after reading all data");
        else begin
            $display("FAIL: FIFO should be empty");
            errors = errors + 1;
        end

        // ------------------------------------------------
        // TEST 3: Full detection and overflow protection
        // ------------------------------------------------
        $display("\nTEST 3: FULL AND OVERFLOW");

        write_item(8'h01);
        write_item(8'h02);
        write_item(8'h03);
        write_item(8'h04);
        write_item(8'h05);
        write_item(8'h06);
        write_item(8'h07);
        write_item(8'h08);

        if (full)
            $display("PASS: FIFO FULL after 8 writes");
        else begin
            $display("FAIL: Full flag not asserted");
            errors = errors + 1;
        end

        wr_ptr_before = dut.wr_ptr;

        @(negedge clk);
        wr_en = 1;
        rd_en = 0;
        data_in = 8'hFF;

        @(posedge clk);
        #1;

        if (dut.wr_ptr == wr_ptr_before)
            $display("PASS: Overflow write rejected");
        else begin
            $display("FAIL: Overflow protection");
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;

        // ------------------------------------------------
        // TEST 4: Underflow protection
        // ------------------------------------------------
        $display("\nTEST 4: UNDERFLOW");

        // Read all 8 entries
        read_item(8'h01);
        read_item(8'h02);
        read_item(8'h03);
        read_item(8'h04);
        read_item(8'h05);
        read_item(8'h06);
        read_item(8'h07);
        read_item(8'h08);

        held_data = data_out;
        rd_ptr_before = dut.rd_ptr;

        @(negedge clk);
        wr_en = 0;
        rd_en = 1;

        @(posedge clk);
        #1;

        if (dut.rd_ptr == rd_ptr_before &&
            data_out === held_data)
            $display("PASS: Underflow read rejected");
        else begin
            $display("FAIL: Underflow protection");
            errors = errors + 1;
        end

        @(negedge clk);
        rd_en = 0;

        // ------------------------------------------------
        // TEST 5: Pointer wraparound / circular reuse
        // ------------------------------------------------
        $display("\nTEST 5: POINTER WRAPAROUND");

        write_item(8'h01);
        write_item(8'h02);
        write_item(8'h03);
        write_item(8'h04);
        write_item(8'h05);
        write_item(8'h06);

        read_item(8'h01);
        read_item(8'h02);
        read_item(8'h03);
        read_item(8'h04);

        write_item(8'h07);
        write_item(8'h08);
        write_item(8'h09);
        write_item(8'h0A);

        read_item(8'h05);
        read_item(8'h06);
        read_item(8'h07);
        read_item(8'h08);
        read_item(8'h09);
        read_item(8'h0A);

        if (empty)
            $display("PASS: Circular buffer reuse");
        else begin
            $display("FAIL: Wraparound test");
            errors = errors + 1;
        end

        // ------------------------------------------------
        // TEST 6: Simultaneous read and write
        // ------------------------------------------------
        $display("\nTEST 6: SIMULTANEOUS READ AND WRITE");

        write_item(8'hA1);
        write_item(8'hB2);
        write_item(8'hC3);

        wr_ptr_before = dut.wr_ptr;
        rd_ptr_before = dut.rd_ptr;

        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        data_in = 8'hD4;

        @(posedge clk);
        #1;

        if (data_out === 8'hA1 &&
            dut.wr_ptr == wr_ptr_before + 1'b1 &&
            dut.rd_ptr == rd_ptr_before + 1'b1)
            $display("PASS: Simultaneous read/write");
        else begin
            $display("FAIL: Simultaneous read/write");
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        read_item(8'hB2);
        read_item(8'hC3);
        read_item(8'hD4);

        // ------------------------------------------------
        // TEST 7: Full FIFO + simultaneous requests
        // ------------------------------------------------
        $display("\nTEST 7: FULL BOUNDARY BEHAVIOR");

        write_item(8'h01);
        write_item(8'h02);
        write_item(8'h03);
        write_item(8'h04);
        write_item(8'h05);
        write_item(8'h06);
        write_item(8'h07);
        write_item(8'h08);

        wr_ptr_before = dut.wr_ptr;
        rd_ptr_before = dut.rd_ptr;

        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        data_in = 8'hFF;

        @(posedge clk);
        #1;

        if (dut.wr_ptr == wr_ptr_before &&
            dut.rd_ptr == rd_ptr_before + 1'b1 &&
            data_out === 8'h01)
            $display("PASS: Full boundary behavior");
        else begin
            $display("FAIL: Full-boundary behavior");
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        // Read remaining original data
        read_item(8'h02);
        read_item(8'h03);
        read_item(8'h04);
        read_item(8'h05);
        read_item(8'h06);
        read_item(8'h07);
        read_item(8'h08);

        // ------------------------------------------------
        // TEST 8: Empty FIFO + simultaneous requests
        // ------------------------------------------------
        $display("\nTEST 8: EMPTY BOUNDARY BEHAVIOR");

        held_data = data_out;
        wr_ptr_before = dut.wr_ptr;
        rd_ptr_before = dut.rd_ptr;

        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        data_in = 8'hAA;

        @(posedge clk);
        #1;

        if (dut.wr_ptr == wr_ptr_before + 1'b1 &&
            dut.rd_ptr == rd_ptr_before &&
            data_out === held_data)
            $display("PASS: Empty boundary behavior");
        else begin
            $display("FAIL: Empty-boundary behavior");
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        // Newly written data must now be readable
        read_item(8'hAA);

        // ------------------------------------------------
        // TEST 9: Output hold behavior
        // ------------------------------------------------
        $display("\nTEST 9: OUTPUT HOLD");

        write_item(8'h55);
        read_item(8'h55);

        held_data = data_out;

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        repeat (2) @(posedge clk);
        #1;

        if (data_out === held_data)
            $display("PASS: Output holds previous value");
        else begin
            $display("FAIL: Output hold");
            errors = errors + 1;
        end

        // ------------------------------------------------
        // TEST 10: Reset during operation
        // ------------------------------------------------
        $display("\nTEST 10: RESET DURING OPERATION");

        write_item(8'h77);
        write_item(8'h88);

        @(negedge clk);
        rst = 1;

        @(posedge clk);
        #1;

        if (dut.wr_ptr == 0 &&
            dut.rd_ptr == 0 &&
            empty && !full &&
            data_out == 0)
            $display("PASS: Reset clears FIFO control state");
        else begin
            $display("FAIL: Reset behavior");
            errors = errors + 1;
        end

        @(negedge clk);
        rst = 0;

        // ------------------------------------------------
        // FINAL RESULT
        // ------------------------------------------------
        $display("\n--------------------------------");
        if (errors == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("TESTS FAILED: %0d errors", errors);
        $display("--------------------------------");

        $finish;
    end

endmodule
