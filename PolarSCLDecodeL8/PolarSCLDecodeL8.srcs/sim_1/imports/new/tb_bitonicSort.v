`timescale 1ns / 1ps


module tb_bitonicSort(    );

reg sysclk;
reg sysres;
reg BS_en;
wire [3:0] index0;
wire [3:0] index1;
wire [3:0] index2;
wire [3:0] index3;
wire [3:0] index4;
wire [3:0] index5;
wire [3:0] index6;
wire [3:0] index7;
wire BS_Updating;
reg [31:0] path_matrix0;
reg [31:0] path_matrix1;
reg [31:0] path_matrix2;
reg [31:0] path_matrix3;
reg [31:0] path_matrix4;
reg [31:0] path_matrix5;
reg [31:0] path_matrix6;
reg [31:0] path_matrix7;
reg [31:0] path_matrix8;
reg [31:0] path_matrix9;
reg [31:0] path_matrix10;
reg [31:0] path_matrix11;
reg [31:0] path_matrix12;
reg [31:0] path_matrix13;
reg [31:0] path_matrix14;
reg [31:0] path_matrix15;
reg DELAY1;
integer i;

initial begin
    sysclk <= 1'b0;
    sysres <= 1'b0;
    #20
    sysres <= 1'b1;
end

always #20 sysclk <= ~sysclk;

always @(posedge sysclk or negedge sysres) begin
    if(sysres == 1'b0) begin
        path_matrix0 <= 31'd0;
        path_matrix1 <= 31'd0;
        path_matrix2 <= 31'd0;
        path_matrix3 <= 31'd0;
        path_matrix4 <= 31'd0;
        path_matrix5 <= 31'd0;
        path_matrix6 <= 31'd0;
        path_matrix7 <= 31'd0;
        path_matrix8 <= 31'd0;
        path_matrix9 <= 31'd0;
        path_matrix10 <= 31'd0;
        path_matrix11 <= 31'd0;
        path_matrix12 <= 31'd0;
        path_matrix13 <= 31'd0;
        path_matrix14 <= 31'd0;
        path_matrix15 <= 31'd0;
        BS_en <= 1'b0;
        DELAY1 <= 1'b0;
    end
    else if(DELAY1 == 1'b0 && BS_Updating == 1'b0) begin
        path_matrix0 <= $random>>25;
        path_matrix1 <= $random>>25;
        path_matrix2 <= $random>>25;
        path_matrix3 <= $random>>25;
        path_matrix4 <= $random>>25;
        path_matrix5 <= $random>>25;
        path_matrix6 <= $random>>25;
        path_matrix7 <= $random>>25;
        path_matrix8 <= $random>>25;
        path_matrix9 <= $random>>25;
        path_matrix10 <=$random>>25;
        path_matrix11 <=$random>>25;
        path_matrix12 <=$random>>25;
        path_matrix13 <=$random>>25;
        path_matrix14 <=$random>>25;
        path_matrix15 <=$random>>25;
        BS_en <= 1'b1; 
        DELAY1 <= 1'b1;
    end
    else if (DELAY1 == 1'b1 && BS_Updating == 1'b0) begin
        BS_en <= 1'b0;
        DELAY1 <= 1'b0;
    end
    else begin
        BS_en <= 1'b0;
    end
end

wire [31:0] lowestPM;

BitonicSort16V2 BitonicSort_inst(
    .sysclk(sysclk),
    .sysres(sysres),
    .BS_en(BS_en),
    .path_matrix0(path_matrix0),
    .path_matrix1(path_matrix1),
    .path_matrix2(path_matrix2),
    .path_matrix3(path_matrix3),
    .path_matrix4(path_matrix4),
    .path_matrix5(path_matrix5),
    .path_matrix6(path_matrix6),
    .path_matrix7(path_matrix7),
    .path_matrix8(path_matrix8),
    .path_matrix9(path_matrix9),
    .path_matrix10(path_matrix10),
    .path_matrix11(path_matrix11),
    .path_matrix12(path_matrix12),
    .path_matrix13(path_matrix13),
    .path_matrix14(path_matrix14),
    .path_matrix15(path_matrix15),
    .index0(index0),
    .index1(index1),
    .index2(index2),
    .index3(index3),
    .index4(index4),
    .index5(index5),
    .index6(index6),
    .index7(index7),
    .lowestPM(lowestPM),
    .BS_Updating(BS_Updating)
    );

endmodule
