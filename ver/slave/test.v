`timescale 1ns/1ps

module test;

`include "test_tasks.vh"

reg        clk=0, rst=1, cen=0, mdn=1, wrn=1;
reg  [7:0] din=8'hff;
wire       busyn, drqn;
wire signed [8:0] sound;
integer    audible, starts=0, idx, sel;
reg        busyn_l=1;

// Stream bytes as sent by the CPU in slave mode, following MAME's upd7759:
// last sample, dummy, address MSB, address LSB, dummy, then the ADPCM blocks.
// The streams are four nibbles at divider 9 and end with a 00 header.
function [7:0] stream(input integer s, input integer i);
    begin
        case(i)
            0: stream = 8'h10;
            5: stream = 8'h89;  // n nibbles, divider 9
            6: stream = 8'h03;  // four nibbles
            7, 8: stream = s==0 ? 8'h77 : 8'hff;
            1, 2, 3, 4, 9: stream = 8'h00; // 9 = end of sample
            default: stream = 8'hff; // what follows the end marker
        endcase
    end
endfunction

always #5 clk=~clk;
always @(posedge clk) cen <= ~cen;

always @(posedge clk) begin
    busyn_l <= busyn;
    if( !rst && busyn_l && !busyn ) starts = starts+1;
end

reg cpu_busy=0;

task automatic cpu_write(input [7:0] data);
    begin
        @(negedge clk);
        while(cpu_busy) @(negedge clk);
        cpu_busy = 1;
        din = data;
        wrn = 0;
        repeat(4) @(negedge clk);
        wrn = 1;
        repeat(4) @(negedge clk);
        cpu_busy = 0;
    end
endtask

// DRQ handler, as the NMI routine of the sound CPU
always @(negedge drqn) begin
    repeat(20) @(negedge clk);
    cpu_write(stream(sel,idx));
    idx = idx+1;
end

task play(input integer s, input toggle);
    integer n0;
    begin
        assert_msg(busyn, "chip must be idle before /MD goes low");
        sel=s; idx=0; n0=starts;
        @(negedge clk);
        mdn = 0;
        repeat(200) @(negedge clk);
        assert_msg(!busyn, "/MD low must start a sample");
        audible=0;
        if( toggle ) begin
            // /MD high during the sample must not stop it, and /MD falling
            // while busy must not queue a new start
            mdn = 1;
            repeat(100) @(negedge clk);
            assert_msg(!busyn, "/MD must toggle while the sample plays");
            mdn = 0;
            repeat(100) @(negedge clk);
        end
        while(!busyn) begin
            @(negedge clk);
            if(s==0 ? sound>0 : sound<0) audible=audible+1;
        end
        $display("Sample %0d: %0d cycles of expected audio",s,audible);
        assert_msg(audible>0, "sample must produce nonzero audio");
        assert_msg(starts==n0+1, "only one start per /MD falling edge");
        // late DRQ answers and writes while idle must not start a sample
        cpu_write(8'hff);
        cpu_write(8'hff);
        repeat(4000) @(negedge clk);
        assert_msg(busyn, "data writes must not start a sample");
        assert_msg(sound==0, "decoder must be silent after sample ends");
        assert_msg(starts==n0+1, "data writes must not start a sample");
        mdn = 1;
        repeat(16) @(negedge clk);
    end
endtask

initial begin
    // /MD low while reset ends: no start
    mdn = 0;
    repeat(8) @(negedge clk);
    rst = 0;
    repeat(2000) @(negedge clk);
    assert_msg(busyn && starts==0, "/MD low at reset release must not start a sample");
    cpu_write(8'h00);
    repeat(2000) @(negedge clk);
    assert_msg(busyn && starts==0, "a write while idle must not start a sample");
    mdn = 1;
    repeat(16) @(negedge clk);
    play(0,0);
    play(1,0); // back to back, no reset
    play(0,1);
    pass();
end

initial begin
    #2000000;
    $display("FAIL: timeout waiting for sample playback");
    $finish;
end

initial begin
    $dumpfile("test.lxt");
    $dumpvars;
    $dumpon;
end

jt7759 uut(
    .rst      ( rst      ),
    .clk      ( clk      ),
    .cen      ( cen      ),
    .stn      ( 1'b1     ),
    .cs       ( 1'b1     ),
    .mdn      ( mdn      ),
    .busyn    ( busyn    ),
    .wrn      ( wrn      ),
    .din      ( din      ),
    .drqn     ( drqn     ),
    .rom_cs   (          ),
    .rom_addr (          ),
    .rom_data ( 8'd0     ),
    .rom_ok   ( 1'b0     ),
    .sound    ( sound    )
);

endmodule
