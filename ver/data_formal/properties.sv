bind jt7759_data jt7759_data_properties u_properties(.*);

module jt7759_data_properties(
    input clk, rst, ctrl_flush, ctrl_busyn, ctrl_cs, ctrl_ok,
    input readin, readin_l, readout, drqn, good,
    input [7:0] ctrl_din, din_mux,
    input [1:0] rd_addr, wr_addr,
    input [3:0] fifo_ok,
    input [16:0] rom_addr, ctrl_addr
);

reg valid = 0;
reg [7:0] expected [0:3];
reg [7:0] result;
wire discard = ctrl_flush || ctrl_busyn;

always @(posedge clk) begin
    valid <= 1;
    if(!valid) assume(rst);
    if(readin && good) expected[wr_addr] <= din_mux;
    if(readout && fifo_ok[rd_addr]) result <= expected[rd_addr];
    if(valid && !rst && !$past(rst)) begin
        if($past(discard)) begin
            assert(!readin && !readin_l && !readout && !ctrl_ok);
            assert(drqn && fifo_ok==0 && rd_addr==0 && wr_addr==0);
        end
        if($past(ctrl_flush)) assert(rom_addr==$past(ctrl_addr));
        if(!$past(discard)) begin
            if(rd_addr!=$past(rd_addr)) begin
                assert(ctrl_din==result);
                assert(ctrl_ok && $past(ctrl_cs));
                assert($past(fifo_ok[rd_addr]));
            end
            if(wr_addr!=$past(wr_addr)) begin
                assert($past(readin && good));
                assert(!$past(fifo_ok[wr_addr]));
            end
        end
        cover(ctrl_flush && readin && !ctrl_busyn);
        cover(ctrl_ok && rd_addr==0);
    end
end

endmodule
