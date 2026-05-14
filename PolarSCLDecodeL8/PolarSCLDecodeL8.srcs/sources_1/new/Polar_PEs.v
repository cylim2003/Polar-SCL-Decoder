`timescale 1ns / 1ps

module Polar_PEs(
    input wire sysclk,
    input wire sysres,
    input wire [31:0] L_a,
    input wire [31:0] L_b,
    input wire [3:0] U_0,
    input wire [4:0] s,
    input wire sel_g,
    output wire [31:0] L_out
);

wire [7:0] L_as [3:0];
wire [7:0] L_bs [3:0];
wire [7:0] L_outs [3:0];

genvar a;
generate 
    for(a=0;a<4;a=a+1) begin
        assign L_as[a] = (s >= 2)  ? L_a[(a*8)+:8] :
                         (s == 1) ? ( (a==0) ? L_a[7:0] : (a==1) ? L_a[15:8] : 8'd0 ) :
                         (s == 0) ? ( (a==0) ? L_a[7:0] : 8'd0 ) : 8'd0;
        assign L_bs[a] = (s >= 2)  ? L_b[(a*8)+:8] :
                         (s == 1) ? ( (a==0) ? L_a[23:16]  : (a==1) ? L_a[31:24]   : 8'd0 ) :
                         (s == 0) ? ( (a==0) ? L_a[15:8] : 8'd0 ) : 8'd0;
    end
endgenerate

assign L_out = {L_outs[3],L_outs[2],L_outs[1],L_outs[0]};

generate 
    for(a=0;a<4;a=a+1)begin :POlAR_PE_GEN
        Polar_PE Polar_PE_inst(
            .sysclk(sysclk),
            .sysres(sysres),
            .L_a(L_as[a]),
            .L_b(L_bs[a]),
            .U_feedback(U_0[a]),
            .sel_g(sel_g),
            .L_out(L_outs[a])
        );
    end
endgenerate

endmodule