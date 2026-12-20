bind jt7759_div jt7759_div_properties u_properties(.*);

module jt7759_div_properties(
    input clk, rst, cen, cen_ctl, cen_dec,
    input [5:0] divby, divby_l, decdiv,
    input [1:0] cnt4
);

reg valid = 0;
reg [7:0] remaining;
reg tick;

always @(posedge clk) begin
    valid <= 1;
    if(!valid) assume(rst);
    tick <= !rst && cen && remaining==0;
    if(rst) remaining <= 3;
    else if(cen) begin
        if(remaining==0) remaining <= {divby<9 ? 6'd9 : divby,2'b11};
        else remaining <= remaining-1'b1;
    end
    if(valid) begin
        if(!rst) begin
            assert(decdiv<=divby_l);
            assert(remaining=={divby_l-decdiv,~cnt4});
        end
        assert(cen_ctl==$past(cen));
        assert(cen_dec==tick);
        cover(cen_dec && remaining==39);
        cover(cen_dec && remaining==255);
    end
end

endmodule
