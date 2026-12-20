bind jt7759_ctrl jt7759_ctrl_properties u_properties(.*);

module jt7759_ctrl_properties(
    input clk, rst, cen_dec, rom_ok, pre_cs, pulse_cs, mdn, busyn, mdn_pin,
    input cs, stn, drqn,
    input [11:0] st,
    input [8:0] data_cnt,
    input [16:0] rom_addr,
    input [7:0] rom_data,
    input [3:0] dec_din, next
);

localparam PLAY=12'd8, READCMD=12'd256;
reg valid = 0;
reg prev_mode, prev_write, requested;
wire consume = !pulse_cs && cen_dec && (!pre_cs || rom_ok);

always @(posedge clk) begin
    valid <= 1;
    if(!valid) assume(rst);
    prev_mode <= !rst && mdn_pin;
    prev_write <= !rst && cs && !stn;
    if(rst || mdn_pin || st==2) requested <= 0;
    if(!rst && !mdn_pin && prev_mode && busyn) requested <= 1;
    if(valid && !rst && !$past(rst)) begin
        assert($onehot(st));
        if($past(st)==2) begin
            if($past(mdn_pin && cs && !stn && !prev_write && drqn)) assert(st==512);
            else if($past(!mdn_pin && requested)) assert(st==1024);
            else assert(st==2);
        end
        if(!busyn && !$past(busyn)) assert(mdn==$past(mdn));
        if($past(st)==PLAY) begin
            if(!$past(consume)) begin
                assert(st==PLAY);
                assert({rom_addr,data_cnt,dec_din}==$past({rom_addr,data_cnt,dec_din}));
            end else begin
                assert(dec_din==$past(pre_cs ? rom_data[7:4] : next));
                if($past(data_cnt)==0) begin
                    assert(st==READCMD && pre_cs && pulse_cs);
                    assert(rom_addr==$past(rom_addr)+17'd1);
                    cover($past(pre_cs) && mdn);
                    cover(!$past(pre_cs) && !mdn);
                end else begin
                    assert(st==PLAY && data_cnt==$past(data_cnt)-1'b1);
                    assert(pre_cs!=$past(pre_cs));
                    assert(rom_addr==$past(rom_addr)+($past(pre_cs) ? 17'd0 : 17'd1));
                    if(!pre_cs) assert(next==$past(rom_data[3:0]));
                end
            end
        end
    end
end

endmodule
