`timescale 1ns / 1ps

module BitonicSort16V2(
    input wire sysclk,
    input wire sysres,
    input wire BS_en,
    input wire [31:0] path_matrix0,
    input wire [31:0] path_matrix1,
    input wire [31:0] path_matrix2,
    input wire [31:0] path_matrix3,
    input wire [31:0] path_matrix4,
    input wire [31:0] path_matrix5,
    input wire [31:0] path_matrix6,
    input wire [31:0] path_matrix7,
    input wire [31:0] path_matrix8,
    input wire [31:0] path_matrix9,
    input wire [31:0] path_matrix10,
    input wire [31:0] path_matrix11,
    input wire [31:0] path_matrix12,
    input wire [31:0] path_matrix13,
    input wire [31:0] path_matrix14,
    input wire [31:0] path_matrix15,
    output wire [3:0] index7,
    output wire [3:0] index6,
    output wire [3:0] index5,
    output wire [3:0] index4,
    output wire [3:0] index3,
    output wire [3:0] index2,
    output wire [3:0] index1,
    output wire [3:0] index0,
    output wire [31:0] lowestPM,
    output reg BS_Updating
    );

reg [35:0] PMindex [15:0];
assign index0 = PMindex[0][3:0];
assign index1 = PMindex[1][3:0];
assign index2 = PMindex[2][3:0];
assign index3 = PMindex[3][3:0];
assign index4 = PMindex[4][3:0];
assign index5 = PMindex[5][3:0];
assign index6 = PMindex[6][3:0];
assign index7 = PMindex[7][3:0];
assign index8 = PMindex[8][3:0];
assign index9 = PMindex[9][3:0];
assign index10 = PMindex[10][3:0];
assign index11 = PMindex[11][3:0];
assign index12 = PMindex[12][3:0];
assign index13 = PMindex[13][3:0];
assign index14 = PMindex[14][3:0];
assign index15 = PMindex[15][3:0];

assign lowestPM = PMindex[0][35:4];
reg [3:0] count;
integer i;
integer j;

always@(posedge sysclk or negedge sysres)begin
    if (sysres == 1'b0) begin
        for (i = 0; i <= 15; i =i +1) begin
            PMindex[i] <= 1'b0;
        end
        count <= 1'b0;
        BS_Updating <= 1'b0;
    end    
    else if(BS_en == 1'b1) begin
        BS_Updating <=1'b1;
        PMindex[0] <= {path_matrix0, 4'd0};
        PMindex[1] <= {path_matrix1, 4'd1};
        PMindex[2] <= {path_matrix2, 4'd2};
        PMindex[3] <= {path_matrix3, 4'd3};
        PMindex[4] <= {path_matrix4, 4'd4};
        PMindex[5] <= {path_matrix5, 4'd5};
        PMindex[6] <= {path_matrix6, 4'd6};
        PMindex[7] <= {path_matrix7, 4'd7};
        PMindex[8] <= {path_matrix8, 4'd8};
        PMindex[9] <= {path_matrix9, 4'd9};
        PMindex[10] <= {path_matrix10, 4'd10};
        PMindex[11] <= {path_matrix11, 4'd11};
        PMindex[12] <= {path_matrix12, 4'd12};
        PMindex[13] <= {path_matrix13, 4'd13};
        PMindex[14] <= {path_matrix14, 4'd14};
        PMindex[15] <= {path_matrix15, 4'd15};
    end
    else if (BS_Updating == 1'b1) begin
        case (count)
            0: begin
                for(i=0;i<15;i=i+4)begin
                    if(PMindex[i][35:4]>PMindex[i+1][35:4])begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                for(i=2;i<15;i=i+4)begin
                    if(PMindex[i][35:4]<PMindex[i+1][35:4])begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                count <= count + 1'b1;
            end
            1: begin
                for (i = 0; i < 15; i= i+8) begin
                    for(j = 0; j<2; j= j+1) begin
                        if(PMindex[i+j][35:4]> PMindex[i+j+2][35:4])begin
                            PMindex[i+j] <= PMindex[i+j+2];
                            PMindex[i+j+2] <= PMindex[i+j];
                        end
                    end
                end
                for (i=4; i<15;i = i+8) begin
                    for(j = 0; j<2; j= j+1) begin
                        if(PMindex[i+j][35:4]< PMindex[i+j+2][35:4])begin
                            PMindex[i+j] <= PMindex[i+j+2];
                            PMindex[i+j+2] <= PMindex[i+j];
                        end
                    end
                end
                count <= count + 1'b1;
            end
            2: begin
                for(i=0;i<15;i= i+8) begin
                    for(j = 0; j<4; j= j+2) begin
                        if (PMindex[i+j][35:4] > PMindex[i+j+1][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+1];
                            PMindex[i+j+1] <= PMindex[i+j];
                        end
                    end
                end
                for(i=4;i<15;i= i+8) begin
                    for(j = 0; j<4; j= j+2) begin
                        if (PMindex[i+j][35:4] < PMindex[i+j+1][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+1];
                            PMindex[i+j+1] <= PMindex[i+j];
                        end
                    end
                end
                count <=count + 1'b1;
            end
            3: begin
                for (i = 0; i < 4; i = i+1) begin
                    if(PMindex[i][35:4]>PMindex[i+4][35:4]) begin
                        PMindex[i] <= PMindex[i+4];
                        PMindex[i+4] <= PMindex[i];
                    end
                end
                for (i =8;i<12;i=i+1) begin
                    if(PMindex[i][35:4]<PMindex[i+4][35:4]) begin
                        PMindex[i] <= PMindex[i+4];
                        PMindex[i+4] <= PMindex[i];
                    end
                end
                count <= count + 1'b1;
            end
            4: begin
                for(i=0;i<8;i= i+4) begin
                    for(j=0;j<2;j= j+1) begin
                        if(PMindex[i+j][35:4]> PMindex[i+j+2][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+2];
                            PMindex[i+j+2] <= PMindex[i+j];
                        end
                    end
                end
                for(i=8;i<15;i= i+4) begin
                    for(j=0;j<2;j= j+1) begin
                        if(PMindex[i+j][35:4]< PMindex[i+j+2][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+2];
                            PMindex[i+j+2] <= PMindex[i+j];
                        end
                    end
                end
                count <= count + 1'b1;
            end
            5: begin
                for(i=0;i<8;i= i+2) begin
                    if (PMindex[i][35:4] > PMindex[i+1][35:4]) begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                for(i=8;i<15;i= i+2) begin
                    if (PMindex[i][35:4] < PMindex[i+1][35:4]) begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                count <= count + 1'b1;
            end
            6: begin
                for(i=0;i<8;i=i+1) begin
                if (PMindex[i][35:4] > PMindex[i+8][35:4]) begin
                        PMindex[i] <= PMindex[i+8];
                        PMindex[i+8] <= PMindex[i];
                    end
                end
                count <= count + 1'b1;
            end
            7: begin
                for(j=0;j<15;j=j+8)begin
                    for (i = 0; i < 4; i = i+1) begin
                        if(PMindex[j+i][35:4]>PMindex[i+4+j][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+4];
                            PMindex[j+i+4] <= PMindex[i+j];
                        end
                    end
                end
                count <= count + 1'b1;
            end
            8: begin
                for(i=0;i<15;i= i+4) begin
                    for(j=0;j<2;j= j+1) begin
                        if(PMindex[i+j][35:4]> PMindex[i+j+2][35:4]) begin
                            PMindex[i+j] <= PMindex[i+j+2];
                            PMindex[i+j+2] <= PMindex[i+j];
                        end
                    end
                end
                count <= count + 1'b1;
            end
            9: begin
                for(i=0;i<15;i= i+2) begin
                    if (PMindex[i][35:4] > PMindex[i+1][35:4]) begin
                        PMindex[i] <= PMindex[i+1];
                        PMindex[i+1] <= PMindex[i];
                    end
                end
                count <= count + 1'b1;
                BS_Updating <= 1'b0;
            end
            default: begin
                count <= count;
            end 
        endcase 
    end
    else begin
        count <= 1'b0;
        BS_Updating <= 1'b0;
    end
end

endmodule
