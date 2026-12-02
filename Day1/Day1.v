// Advent of Code 2026, Day 1 (part 1): "Dusty Shed"
// Find the three most frequent IDs and multiply them together.
//
// Streams the puzzle input in as raw ASCII bytes, one per clock.
// Phase 1 (STREAM): parse decimal numbers, bump a counter per ID (the histogram).
// Phase 2 (SWEEP):  walk every counter once, keeping a sorted top-3.
// Phase 3 (DONE):   answer = id1 * id2 * id3.
//
// Set ID_BITS so 2**ID_BITS is larger than the biggest ID in your input.

module day1 #(
    parameter ID_BITS  = 16,   // IDs 0..65535
    parameter CNT_BITS = 16    // max times a single ID can appear
) (
    input  wire        clk,
    input  wire        rst,
    input  wire [7:0]  byte_in,
    input  wire        byte_valid,
    input  wire        end_of_input,   // pulse once after the last byte
    output reg  [63:0] answer,
    output reg         done
);
    localparam DEPTH = 1 << ID_BITS;

    localparam S_STREAM = 2'd0,
               S_SWEEP  = 2'd1,
               S_DONE   = 2'd2;

    reg [1:0] state;

    // ---------------- histogram memory ----------------
    reg [CNT_BITS-1:0] counts [0:DEPTH-1];
    integer i;
    initial for (i = 0; i < DEPTH; i = i + 1) counts[i] = 0;

    // ---------------- parser ----------------
    reg [31:0] acc;          // number being built
    reg        have_digit;   // saw at least one digit on this line

    wire is_digit = (byte_in >= "0") && (byte_in <= "9");
    wire is_nl    = (byte_in == 8'h0A);

    // ---------------- top-3 tracker ----------------
    reg [ID_BITS-1:0]  addr;           // sweep address
    reg [CNT_BITS-1:0] c1, c2, c3;     // counts, c1 >= c2 >= c3
    reg [ID_BITS-1:0]  id1, id2, id3;  // matching IDs
    wire [CNT_BITS-1:0] c = counts[addr];

    always @(posedge clk) begin
        if (rst) begin
            state      <= S_STREAM;
            acc        <= 0;
            have_digit <= 0;
            addr       <= 0;
            //c1 <= 0; c2 <= 0; c3 <= 0;
            c1 <= {CNT_BITS{1'b1}};  // all ones = biggest possible count
            c2 <= {CNT_BITS{1'b1}};
            c3 <= {CNT_BITS{1'b1}};
            id1 <= 0; id2 <= 0; id3 <= 0;
            answer     <= 0;
            done       <= 0;
        end else begin
            case (state)
            // ------------------------------------------------------------
            S_STREAM: begin
                if (byte_valid) begin
                    if (is_digit) begin
                        acc        <= acc * 10 + (byte_in - "0");
                        have_digit <= 1;
                    end else if (is_nl) begin
                        if (have_digit)
                            counts[acc[ID_BITS-1:0]] <= counts[acc[ID_BITS-1:0]] + 1;
                        acc        <= 0;
                        have_digit <= 0;
                    end
                    // anything else (e.g. '\r') is ignored
                end
                if (end_of_input) begin
                    // count a final number with no trailing newline
                    if (have_digit)
                        counts[acc[ID_BITS-1:0]] <= counts[acc[ID_BITS-1:0]] + 1;
                    acc        <= 0;
                    have_digit <= 0;
                    addr       <= 0;
                    state      <= S_SWEEP;
                end
            end
            // ------------------------------------------------------------
            S_SWEEP: begin
                // insert (c, addr) into the sorted top 3
                // if (c > c1) begin
                //     c3 <= c2;  id3 <= id2;
                //     c2 <= c1;  id2 <= id1;
                //     c1 <= c;   id1 <= addr;
                // end else if (c > c2) begin
                //     c3 <= c2;  id3 <= id2;
                //     c2 <= c;   id2 <= addr;
                // end else if (c > c3) begin
                //     c3 <= c;   id3 <= addr;
                // end

                // if (addr == DEPTH - 1)
                //     state <= S_DONE;
                // else
                //     addr <= addr + 1;

                // keep the 3 smallest non-zero counts, c1 <= c2 <= c3
                if (c != 0) begin
                    if (c < c1) begin
                        c3 <= c2;  id3 <= id2;
                        c2 <= c1;  id2 <= id1;
                        c1 <= c;   id1 <= addr;
                    end else if (c < c2) begin
                        c3 <= c2;  id3 <= id2;
                        c2 <= c;   id2 <= addr;
                    end else if (c < c3) begin
                        c3 <= c;   id3 <= addr;
                    end
                end
            
                if (addr == DEPTH - 1)
                    state <= S_DONE;
                else
                    addr <= addr + 1;
             end

            // ------------------------------------------------------------
            S_DONE: begin
                answer <= id1 * id2 * id3;
                done   <= 1;
            end
            endcase
        end
    end
endmodule