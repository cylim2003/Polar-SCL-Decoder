`timescale 1ns / 1ps

module SCL_TopV1#(
    localparam S_IDLE = 2'd0,
    localparam S_WRITE = 2'd1,
    localparam S_READ = 2'd2,
    localparam IDLE = 3'b0,
    localparam READ = 3'b1,
    localparam JUDGE = 3'd2,
    localparam BSort = 3'd3,
    localparam SoftCopy = 3'd4,
    localparam PSupdate = 3'd5,
    localparam Next = 3'd6,
    localparam STAGES = 10,
    parameter N= 1024,
    parameter L = 8
)(
    input wire sysclk,
    input wire sysres,
    input wire [31:0] LLR,
    // output reg [N-1:0] U,
    output reg [L-1:0] dout,
    output reg COMPLETED,
    output wire [L-1:0] readComplete
    );

reg [31:0] din[L-1:0];
reg [1:0] CONTROL_DELAY1;
reg [1:0] CONTROL_DELAY2;
reg [1:0] CONTROL_DELAY3;
reg [1:0] CONTROL_DELAY4;
reg [10:0] i; //max 1024
reg [4:0] s; //max 10 
reg [31:0] L_a[L-1:0];
reg [31:0] L_b[L-1:0];
wire [3:0] U_feedback [L-1:0];
wire sel_g;
wire signed [31:0] L_out[L-1:0];
reg [1:0] CONTROL [0:STAGES];
wire [L-1:0] DONE [0:STAGES];
wire [31:0] douta [0:STAGES][L-1:0];
wire [31:0] doutb [0:STAGES][L-1:0];
integer x;
integer k;
integer c;
reg readEn;     
reg writeEn;    
reg doneWriting;
wire isUpdating[L-1:0]; 
assign sel_g = (i>>s)&1;
reg tempU[L-1:0];
reg DELAY;
reg [4:0] s_next;
wire Qcheck;
reg en_Q;
// reg [STAGES-1:0] RamPath[1:0]; //

reg [2:0] splitPath;

reg [31:0] path_metric [(2*L-1):0];

wire [31:0] pathInputdouta[L-1:0];
wire [31:0] pathInputdoutb[L-1:0];
wire [31:0] pathReadInput[L-1:0];
wire [31:0] pathOutputdouta[L-1:0]; // cross module partialsum output for sharing info
wire [31:0] pathOutputdoutb[L-1:0]; //
wire [31:0] pathReadOutput[L-1:0]; 
wire [31:0] crossTempUOutput[L-1:0];
wire [31:0] crossTempUInput[L-1:0];

reg [2:0] SoftCopyState;
reg [3:0] displacmentcount;
reg [3:0] displacmentcount2;
reg [2:0] LLR_stage[L-1:0][STAGES -1:0];
reg [2:0] tempLLR_stage[L-1:0][STAGES -1:0];
reg [2:0] PS_stage[L-1:0][31:0]; 
reg [2:0] tempPS_stage[L-1:0][31:0]; 
wire [5:0] ps_cur_page;
wire [5:0] PS_current_RamPage[L-1:0];
wire [5:0] updateRamPageOffset[L-1:0];
wire [31:0] lowestPM;
assign ps_cur_page = i[STAGES:5];
reg DELAY1;
genvar v;
genvar t;
genvar a;
genvar z;
genvar y;

generate
    for(t=0;t<L;t=t+1) begin
        assign pathInputdouta[t] = pathOutputdouta[PS_stage[t][ps_cur_page-updateRamPageOffset[0]]];
        assign pathReadInput[t] = pathReadOutput[PS_stage[t][PS_current_RamPage[t]]];
        assign crossTempUInput[t] = crossTempUOutput[PS_stage[t][ps_cur_page]];
    end
endgenerate

reg BS_en;
wire [3:0] index[L-1:0];

// wire [31:0] minimum_path_metric;
// generate
//     for (a = 0; a < L; a = a + 1) begin : assign_llr
//         assign minimum_path_metric = (L_out[a][7]) ? -{L_out[a][7], L_out[a]} : {1'b0, L_out[a]}; 
//     end
// endgenerate

reg [L-1:0] winnerFlag;
reg [3:0] newPath[L-1:0];
wire BS_Updating;

wire [8:0] llr_abs[L-1:0];
wire [8:0] penalty[L-1:0];

generate
    for (a = 0; a < L; a = a + 1) begin : assign_llr
        assign llr_abs[a] = (L_out[a][7]) ? -{L_out[a][7], L_out[a]} : {1'b0, L_out[a]}; 
    end
endgenerate
generate
    for (a = 0; a < L; a = a + 1) begin 
        // assign penalty[a] = (llr_abs[a] >15)? 8'd15: llr_abs[a];    
        assign penalty[a] = llr_abs[a];
    end
endgenerate
// generate
//     for (a = 0; a < L; a = a + 1) begin
//         wire signed [8:0] llr_ext;
//         assign llr_ext = {L_out[a][7], L_out[a]};  // sign extend

//         assign llr_abs[a] = llr_ext[8]   // 用 sign bit
//                           ? ((-llr_ext == 0) ? 9'd1 : -llr_ext)
//                           : ((llr_ext == 0) ? 9'd1 : llr_ext);
//     end
// endgenerate

reg [2:0] STATE;
generate
    for(y=0;y<L; y= y+1) begin 
        for (z = 0; z < STAGES; z = z + 1) begin : RAM_GEN
            LLR_RAM #(   
                .STAGE(z)
            )LLR_RAM_inst(
                .sysclk(sysclk),
                .sysres(sysres),
                .CONTROL(CONTROL[z+1]), // 0 = IDLE, 01 = WRITE, 10 = READ
                .din(din[y]),
                .douta(douta[z+1][y]),
                .doutb(doutb[z+1][y]),
                .DONE(DONE[z+1][y])
            );
        end
    end
endgenerate

generate 
    for (v = 0; v < L; v = v + 1) begin : PE_GEN
        Polar_PEs Polar_PEs_inst(
            .sysclk(sysclk),
            .sysres(sysres),
            .L_a(L_a[v]),
            .L_b(L_b[v]),
            .U_0(U_feedback[v]),
            .sel_g(sel_g),
            .s(s),
            .L_out(L_out[v])
        );
    end
endgenerate

generate
    for (t = 0; t< L; t = t+1) begin: PS_GEN
        Partial_SumV3 #(
            .N(N),
            .STAGES(STAGES)
        ) PartialSum_inst(
            .sysclk(sysclk),
            .sysres(sysres),
            .i(i),
            .s(s),
            .U_input(tempU[t]),
            .readEn(readEn),
            .writeEn(writeEn),
            .COMPLETED(COMPLETED),
            .crossTempU(crossTempUInput[t]),
            .pathInputdouta(pathInputdouta[t]),
            .pathReadInput(pathReadInput[t]),
            .pathInputdoutb(pathInputdoutb[t]),
            .pathOutputdouta(pathOutputdouta[t]),
            .pathOutputdoutb(pathOutputdoutb[t]),
            .pathReadOutput(pathReadOutput[t]),
            .tempU(crossTempUOutput[t]),
            .isUpdating(isUpdating[t]), 
            .readComplete(readComplete[t]),
            .U_feedback(U_feedback[t]),
            .updateRamPageOffset(updateRamPageOffset[t]),
            .current_RamPage(PS_current_RamPage[t])
            );
    end
endgenerate


always @(posedge sysclk or negedge sysres) begin
    if (sysres == 1'b0) begin
        i<= 11'b0;
        s<= STAGES;
        for (x = 0; x < L; x = x +1) begin
            din[x] <= 8'd0;
            tempU[x] <= 1'b0;
            L_a[x] <= 8'b0;
            L_b[x] <= 8'b0;
            newPath[x] <= 1'b0;
            for(k=0; k < STAGES;k = k +1)begin
                LLR_stage[x][k] <= 2'b0 + x;
                tempLLR_stage[x][k] <= 2'b0 + x;
            end
        end
        for(x=0; x< 2*L; x= x+1)begin
            path_metric[x] <= 32'b0;
            for(k =0; k < 32; k=k+1)begin
                PS_stage[x][k] <= 1'b0 +x;
                tempPS_stage[x][k] <= 1'b0 +x;
            end
        end
        writeEn <= 1'b0;
        readEn <= 1'b0;
        s_next <= 1'b0;
        COMPLETED <= 1'b0;
        for(x=0;x<=STAGES;x=x+1) begin
            CONTROL[x] <= S_IDLE;
        end
        CONTROL_DELAY1 <= 2'b0;
        CONTROL_DELAY2 <= 2'b0;
        CONTROL_DELAY3 <= 2'b0;
        CONTROL_DELAY4 <= 2'b0;
        doneWriting <= 1'b0;
        en_Q <= 1'b1;
        BS_en<= 1'b0;
        STATE <= READ;
        splitPath<= 1'b0;
        SoftCopyState<= 1'b0;
        DELAY1<=1'b0;
        winnerFlag<= 1'b0;
        displacmentcount <= 1'b0;
        displacmentcount2 <= 1'b0;
    end
    else if (COMPLETED == 1'b0) begin
        case (s)
            STAGES: begin
                if (DONE[s][0] == 1'b1 && DONE[s][1] == 1'b1) begin
                    s <= s -1'b1;
                    CONTROL[s] <= S_IDLE;
                    CONTROL_DELAY1 <= S_IDLE;
                    CONTROL_DELAY2 <= S_IDLE;
                    CONTROL_DELAY3 <= S_IDLE;
                    CONTROL_DELAY4 <= S_IDLE;
                    writeEn <= 1'b0;
                    readEn <= 1'b0;
                    for (x = 0; x < L; x = x +1) begin
                        din[x] <= 8'd0;
                        LLR_stage[x][s]<= x;
                    end
                end
                else begin
                    CONTROL[s] <= S_WRITE;
                    for (x = 0; x < L; x = x +1) begin
                        din[x] <= LLR;
                    end
                end
            end
            0: begin
                case (STATE)
                    READ: begin
                        DELAY1 <= 1'b0;
                        if(CONTROL_DELAY2 == S_WRITE) begin //T0-> readPS T1 -> wait T2 -> Read LLr T3 wait T4 -> write LLR
                            CONTROL[s+1] <= S_READ;
                        end
                        CONTROL_DELAY4 <= CONTROL_DELAY3;
                        if (CONTROL_DELAY3 == S_WRITE) begin
                            STATE <= JUDGE;
                        end
                        CONTROL_DELAY3 <= CONTROL_DELAY2;
                        CONTROL_DELAY2 <= CONTROL_DELAY1;
                        CONTROL_DELAY1 <= S_WRITE;
                        doneWriting <=1'b0;
                        // if (sel_g == 1'b1&& CONTROL_DELAY2 == S_READ) begin
                        if (sel_g == 1'b1) begin
                            readEn <= 1'b1;
                        end
                        else begin
                            readEn <= 1'b0;
                        end
                        if(i+1 < N) begin
                            for (k = 10; k >= 0; k = k - 1) begin
                                if (!i[k]) begin 
                                    s_next <= k;
                                end
                            end
                        end
                        else begin
                            s_next <= 1'b1;
                        end
                        for (x = 0; x < L; x = x + 1 )begin
                            L_a[x] <= douta[s+1][LLR_stage[x][0]];
                            L_b[x] <= doutb[s+1][LLR_stage[x][0]];
                        end
                    end
                    JUDGE: begin
                        if (isUpdating[0] == 1'b0 && isUpdating[1] == 1'b0 && writeEn == 1'b0 && doneWriting == 1'b0) begin
                            readEn <= 1'b0;
                            if (readEn == 1'b0) begin
                                if(Qcheck == 1'b0) begin    //all pathmatrix penalty
                                    for (x = 0; x < L; x = x +1) begin
                                        tempU[x] <= 1'b0;
                                        if(L_out[x] <0) begin 
                                            path_metric[x] <= path_metric[x] + penalty[x];
                                            path_metric[x+8] <= path_metric[x] + penalty[x];
                                        end
                                    end
                                    STATE <= PSupdate;
                                    writeEn<= 1'b1;
                                end
                                else begin
                                    DELAY1 <= 1'b1;
                                    if (DELAY1 == 1'b0) begin
                                        for (x = 0; x < L; x = x +1) begin
                                            tempU[x] <= (L_out[x][7])?1'b1:1'b0;
                                        end
                                        case(splitPath)
                                            0: begin
                                                path_metric[1] <= path_metric[0] + penalty[0];
                                                path_metric[9] <= path_metric[0] + penalty[0];
                                            end
                                            1: begin
                                                for(x=2;x<4;x=x+1) begin
                                                    path_metric[x] <= path_metric[x-2] + penalty[x-2];
                                                    path_metric[x+8] <= path_metric[x-2] + penalty[x-2];
                                                end
                                            end
                                            2: begin
                                                for(x=4;x<8;x=x+1) begin
                                                    path_metric[x] <= path_metric[x-4] + penalty[x-4];
                                                    path_metric[x+8] <= path_metric[x-4] + penalty[x-4];
                                                end
                                            end
                                            3: begin
                                                for (x = 0; x < L; x = x +1) begin
                                                    path_metric[x+8]<= path_metric[x] + penalty[x];
                                                end
                                            end
                                        endcase
                                    end
                                    else begin
                                        case(splitPath) 
                                            0: begin
                                                tempU[1] <= ~tempU[0];
                                                // path_metric[1] <= path_metric[0] + penalty[0];
                                                // path_metric[9] <= path_metric[0] + penalty[0];
                                                for(k = 0; k < STAGES; k = k +1) begin
                                                    LLR_stage[1][k] <= LLR_stage[0][k];
                                                end
                                                for(x=0;x<32;x=x+1) begin
                                                    if (x <= ps_cur_page)begin 
                                                        PS_stage[1][x] <= PS_stage[0][x];
                                                    end
                                                end
                                                splitPath <= 1'b1;
                                                STATE<= PSupdate;
                                                writeEn <= 1'b1;
                                            end
                                            1: begin
                                                for(x=2;x<4;x=x+1) begin
                                                    tempU[x] <= ~tempU[x-2];
                                                    // path_metric[x] <= path_metric[x-2] + penalty[x-2];
                                                    // path_metric[x+8] <= path_metric[x-2] + penalty[x-2];
                                                    for(k = 0; k < STAGES; k = k +1) begin
                                                        LLR_stage[x][k] <= LLR_stage[x-2][k];
                                                    end
                                                    for(k=0;k<32;k=k+1) begin
                                                        if (k <= ps_cur_page)begin
                                                            PS_stage[x][k] <= PS_stage[x-2][k];
                                                        end
                                                    end
                                                end
                                                splitPath <= splitPath +1'b1;
                                                STATE<= PSupdate;
                                                writeEn <= 1'b1;
                                            end
                                            2:begin
                                                for(x=4;x<8;x=x+1) begin
                                                    tempU[x] <= ~tempU[x-4];
                                                    // path_metric[x] <= path_metric[x-4] + penalty[x-4];
                                                    // path_metric[x+8] <= path_metric[x-4] + penalty[x-4];
                                                    for(k = 0; k < STAGES; k = k +1) begin
                                                        LLR_stage[x][k] <= LLR_stage[x-4][k];
                                                    end
                                                    for(c=0;c<32;c=c+1) begin
                                                        if (c <= ps_cur_page) begin
                                                            PS_stage[x][c] <= PS_stage[x-4][c];
                                                        end
                                                    end
                                                end
                                                STATE<= PSupdate;
                                                writeEn <= 1'b1;
                                                splitPath <= splitPath + 1'b1;
                                            end
                                            3: begin
                                                for (x = 0; x < L; x = x +1) begin
                                                    // if(penalty[x] == 0) begin
                                                    //     path_metric[x+8]<= path_metric[x] + 5'd40;
                                                    // end
                                                    // else begin
                                                    //     path_metric[x+8]<= path_metric[x] + llr_abs[x];
                                                    // end
                                                    // path_metric[x+8]<= path_metric[x] + penalty[x];
                                                end
                                                for(x=0; x< L; x= x+1)begin
                                                    for(k =0; k < 32; k=k+1)begin
                                                        tempPS_stage[x][k] <= PS_stage[x][k];
                                                    end
                                                end
                                                for (x=0;x<L; x = x+1) begin
                                                    for (k=0;k<STAGES;k=k+1)begin
                                                        tempLLR_stage[x][k] <= LLR_stage[x][k];
                                                    end
                                                end
                                                STATE <= BSort;
                                                BS_en <= 1'b1;
                                            end
                                        endcase
                                    end
                                end
                            end
                        end
                    end
                    BSort: begin
                        if(BS_en == 1'b1) begin
                            BS_en <= 1'b0;
                        end
                        if (BS_en == 1'b0 && BS_Updating== 1'b0) begin
                            if (Qcheck == 1'b1 && splitPath >= 2'd3) begin
                                STATE <= SoftCopy;   
                                SoftCopyState <= 1'b0;
                                winnerFlag <= 1'b0;
                                displacmentcount<= 1'b0;
                                displacmentcount2<= 1'b0;
                                for (x =0; x < L; x=x+1) begin
                                    newPath[x] <= 1'b0;
                                end
                            end
                            else begin
                                writeEn <= 1'b1;
                                STATE<= PSupdate;
                            end
                        end
                    end
                    SoftCopy: begin
                    case (SoftCopyState)
                        0: begin
                            for (x = 0; x < 2*L; x = x +1) begin
                                path_metric[x]<= path_metric[x] -lowestPM;
                            end
                            for(k=0; k<L; k=k+1)begin
                                for(x=0; x<L; x=x+1)begin
                                    if(index[x] == k) begin
                                        winnerFlag[k] <= 1'b1;
                                    end
                                end
                                if(index[k]>7)begin
                                    newPath[displacmentcount] <= (index[k]);
                                    displacmentcount = displacmentcount + 1'b1;
                                end
                            end
                            SoftCopyState <= 1'b1;
                        end
                        1: begin
                            if(i<0 ) begin
                                for(k=0;k<STAGES;k=k+1)begin
                                    LLR_stage[0][k] <= LLR_stage[1][k];
                                    LLR_stage[1][k] <= LLR_stage[0][k];
                                end
                                for(c=0;c<32;c=c+1) begin
                                    if (c <= ps_cur_page) begin
                                        PS_stage[0][c] <= PS_stage[1][c];
                                        PS_stage[1][c] <= PS_stage[0][c];
                                    end
                                end
                                path_metric[1] <= path_metric[0];
                                path_metric[0] <= path_metric[1];
                                tempU[1] <= tempU[0];
                                tempU[0] <= tempU[1];
                            end
                            else begin
                                for(x=0;x <L; x=x+1)begin 
                                    if(winnerFlag[x] == 1'b0)begin
                                        for(k = 0; k < STAGES; k = k +1) begin
                                            LLR_stage[x][k] <= tempLLR_stage[newPath[displacmentcount2]-8][k];
                                        end
                                        for(c=0;c<32;c=c+1) begin
                                            if (c <= ps_cur_page) begin
                                                PS_stage[x][c] <= tempPS_stage[newPath[displacmentcount2]-8][c];
                                            end
                                        end
                                        path_metric[x] <= path_metric[newPath[displacmentcount2]];
                                        path_metric[x+8] <= path_metric[newPath[displacmentcount2]];
                                        tempU[x] <= ~tempU[newPath[displacmentcount2]-8];
                                        displacmentcount2 = displacmentcount2+1'b1;
                                    end
                                end 
                            end
                            writeEn <= 1'b1;
                            STATE <= PSupdate;
                        end
                    endcase
                    end
                    PSupdate: begin
                        if (writeEn == 1'b1) begin
                            writeEn <= 1'b0;
                            doneWriting <= 1'b1;
                        end
                        else if (isUpdating[0]==1'b0 && isUpdating[1] == 1'b0 & doneWriting == 1'b1 )begin
                            s<= s_next;
                            i <= i+1'b1;
                            CONTROL_DELAY1 <= S_IDLE;
                            CONTROL_DELAY2 <= S_IDLE;
                            CONTROL_DELAY3 <= S_IDLE;
                            CONTROL_DELAY4 <= S_IDLE;
                            doneWriting <= 1'b0;
                            STATE <= READ;
                            for(x=0;x<L;x=x+1)begin
                                PS_stage[x][ps_cur_page] <= 1'b0 +x;
                            end
                        end
                        CONTROL[1] <= S_IDLE;
                    end
                    // Next: begin

                    // end
                endcase
            end
        
            default: begin
                if(i== N) begin
                    COMPLETED <= 1'b1;
                    s <= 1'bz;
                    i<= 1'bz;
                    DELAY1 <= 1'b0;
                end
                else if (DONE[s][0] == 1'b1 && DONE[s][1] == 1'b1) begin 
                    doneWriting <= 1'b0;
                    CONTROL[s+1]<= S_IDLE;
                    CONTROL[s] <= S_IDLE;
                    CONTROL_DELAY1 <= S_IDLE;
                    CONTROL_DELAY2 <= S_IDLE;
                    CONTROL_DELAY3 <= S_IDLE;
                    CONTROL_DELAY4 <= S_IDLE;
                    for (x = 0; x < L; x = x +1) begin
                        din[x] <= 8'd0;
                        LLR_stage[x][s-1]<= x;
                        // LLR_stage[x][s]<= x;
                    end
                    s <= s-1'b1;
                    readEn <= 1'b0;
                    writeEn <= 1'b0;
                end
                else begin
                    if(CONTROL_DELAY2 == S_WRITE) begin //T0-> readPS T1 -> wait T2 -> Read LLr T3 wait T4 -> write LLR
                        CONTROL[s+1] <= S_READ;
                    end
                    // if (sel_g == 1'b1 && CONTROL_DELAY2 == S_WRITE) begin
                    if (sel_g == 1'b1) begin
                        readEn <= 1'b1; 
                    end
                    else begin
                        readEn <= 1'b0;
                    end

                    for (x = 0; x < L; x = x + 1 )begin
                        L_a[x] <= douta[s+1][LLR_stage[x][s]];
                        L_b[x] <= doutb[s+1][LLR_stage[x][s]];
                    end
                    for (x = 0; x < L; x = x +1) begin
                        din[x] <= L_out[x];
                    end
                    CONTROL[s] <= CONTROL_DELAY4;
                    CONTROL_DELAY4 <= CONTROL_DELAY3;
                    CONTROL_DELAY3 <= CONTROL_DELAY2;
                    CONTROL_DELAY2 <= CONTROL_DELAY1;
                    CONTROL_DELAY1 <= S_WRITE;
                    doneWriting <= 1'b0;
                end
            end
        endcase
    end
end


reg [10:0] outputCount;
reg [10:0] biterror[L-1:0];
wire U_check_output;
reg U_check_en;
reg DELAYread;
always @(posedge sysclk or negedge sysres) begin
    if (sysres == 1'b0) begin
        dout <= 1'b0;
        DELAY <= 1'b0;
        DELAYread <= 1'b0;
        outputCount<=1'b0;
        for(x = 0;x<L;x=x+1) begin
            biterror[x] <= 1'b0;
        end
        U_check_en <= 1'b0;
    end
    else if (COMPLETED==1'b1 && readComplete[0] == 1'b0 && readComplete[1] == 1'b0) begin
        DELAY <= 1'b1;
        DELAYread <= DELAY;
        U_check_en <= 1'b1;
        if(DELAYread == 1'b1)begin
            outputCount <= outputCount +1'b1;
        end
        if (DELAY == 1'b1) begin
            for(x =0;x<L;x=x+1) begin
                dout[x] <= U_feedback[x][0];
                if(U_check_output != dout[x])begin
                    biterror[x] <= biterror[x] + 1'b1;
                end
            end
        end
        else begin
            dout <= 1'b0;
        end
    end
    else begin
        outputCount<= outputCount;
        dout<= 1'b0;
    end
end

blk_mem_gen_1 Q_sequence (
  .clka(sysclk),    // input wire clka
  .ena(en_Q),      // input wire ena
  .addra(i),  // input wire [9 : 0] addra
  .douta(Qcheck)  // output wire [0 : 0] douta
);

BitonicSort16V2 BitonicSort16V2_inst(
    .sysclk(sysclk),
    .sysres(sysres),
    .BS_en(BS_en),
    .path_metric0 (path_metric[0]),
    .path_metric1 (path_metric[1]),
    .path_metric2 (path_metric[2]),
    .path_metric3 (path_metric[3]),
    .path_metric4 (path_metric[4]),
    .path_metric5 (path_metric[5]),
    .path_metric6 (path_metric[6]),
    .path_metric7 (path_metric[7]),
    .path_metric8 (path_metric[8]),
    .path_metric9 (path_metric[9]),
    .path_metric10(path_metric[10]),
    .path_metric11(path_metric[11]),
    .path_metric12(path_metric[12]),
    .path_metric13(path_metric[13]),
    .path_metric14(path_metric[14]),
    .path_metric15(path_metric[15]),
    .index0(index[0]),
    .index1(index[1]),
    .index2(index[2]),
    .index3(index[3]),
    .index4(index[4]),
    .index5(index[5]),
    .index6(index[6]),
    .index7(index[7]),
    .lowestPM(lowestPM),
    .BS_Updating(BS_Updating)
    );
blk_mem_gen_2 U_check (
  .clka(sysclk),    // input wire clka
  .ena(U_check_en),      // input wire ena
  .addra(outputCount),  // input wire [9 : 0] addra
  .douta(U_check_output)  // output wire [0 : 0] douta
);
endmodule