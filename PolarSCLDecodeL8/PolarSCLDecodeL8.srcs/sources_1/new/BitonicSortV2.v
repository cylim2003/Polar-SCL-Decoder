`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.04.2026 14:11:58
// Design Name: 
// Module Name: BitonicSortV2
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module BitonicSortV2(
    input wire sysclk,
    input wire sysres,
    input wire BS_en,
    input wire [31:0] path_matrix0,
    input wire [31:0] path_matrix1,
    input wire [31:0] path_matrix2,
    input wire [31:0] path_matrix3,
    output wire [1:0] index0,
    output wire [1:0] index1,
    output reg BS_Updating
    );

reg [3:0] count;
reg [33:0] PMindex[3:0];
integer x;
integer i;
reg [33:0] temp;
assign index0 = PMindex[0][1:0];
assign index1 = PMindex[1][1:0];

always @(posedge sysclk or negedge sysres) begin
    if(sysres == 1'b0) begin
        for(x =0; x < 4; x=x+1) begin
            PMindex[i] <= 1'b0;
        end
        count <= 1'b0;
        BS_Updating <= 1'b0;
    end
    else if(BS_en == 1'b1) begin
            PMindex[0] <= {path_matrix0,2'b0};
            PMindex[1] <= {path_matrix1,2'b1};
            PMindex[2] <= {path_matrix2,2'b10};
            PMindex[3] <= {path_matrix3,2'b11};
            BS_Updating <= 1'b1;
    end
    else if(BS_Updating == 1'b1) begin
        case(count) 
            0: begin
                if(PMindex[0][33:2] > PMindex[1][33:2]) begin
                    PMindex[0] <= PMindex[1];
                    PMindex[1] <= PMindex[0];
                end
                if(PMindex[2][33:2] < PMindex[3][33:2]) begin
                    PMindex[2]<= PMindex[3];
                    PMindex[3]<= PMindex[2];
                end
                count <= 1'b1;
            end
            1: begin
                for(i = 0; i < 2; i = i+1) begin
                    if(PMindex[i][33:2]>PMindex[i+2][33:2]) begin
                        PMindex[i+2]<=PMindex[i];
                        PMindex[i]<=PMindex[i+2];
                    end
                end
                count <= count + 1'b1;
            end
            2: begin
                for(i = 0; i < 2; i = i+1) begin
                    if (PMindex[i][33:2] > PMindex[i+1][33:2]) begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                count <= count;
                BS_Updating <= 1'b0;
            end
            default: begin
                count <= count;
            end
        endcase
    end
    else begin
        count <= 1'b0;
    end
end


endmodule
