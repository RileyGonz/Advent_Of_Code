// Testbench: feeds a text file into day1 one byte per clock.
// Usage:  vvp sim +input=input.txt
`timescale 1ns/1ps

module tb_day1;
    reg        clk = 0;
    reg        rst = 1;
    reg  [7:0] byte_in = 0;
    reg        byte_valid = 0;
    reg        end_of_input = 0;
    wire [63:0] answer;
    wire        done;

    day1 #(.ID_BITS(16)) dut (
        .clk(clk), .rst(rst),
        .byte_in(byte_in), .byte_valid(byte_valid),
        .end_of_input(end_of_input),
        .answer(answer), .done(done)
    );

    always #5 clk = ~clk;

    integer fd, ch;
    integer cycles = 0;
    reg [1023:0] path;

    always @(posedge clk) cycles <= cycles + 1;

    initial begin
        if (!$value$plusargs("input=%s", path)) path = "input.txt";
        fd = $fopen(path, "r");
        if (fd == 0) begin
            $display("Could not open %0s", path);
            $finish;
        end

        repeat (2) @(posedge clk);
        rst <= 0;

        // stream the file in
        ch = $fgetc(fd);
        while (ch != -1) begin
            @(posedge clk);
            byte_in    <= ch[7:0];
            byte_valid <= 1;
            ch = $fgetc(fd);
        end
        @(posedge clk);
        byte_valid   <= 0;
        end_of_input <= 1;
        @(posedge clk);
        end_of_input <= 0;
        $fclose(fd);

        wait (done);
        @(posedge clk);
        $display("Top 3: %0d (x%0d), %0d (x%0d), %0d (x%0d)",
                 dut.id1, dut.c1, dut.id2, dut.c2, dut.id3, dut.c3);
        $display("Answer: %0d", answer);
        $display("Took %0d clock cycles", cycles);
        $finish;
    end
endmodule