`timescale 1ns/1ps

module popet_adder_tree #(
    parameter logic signed [7:0] TAU_ACT = -8'sd18 //threshold activation
) (
    input  logic signed [4:0] w0, w1, w2, w3, w4,
    output logic signed [7:0] w_sigma,
    output logic              predict_offchip
);
    //intermediate sum vars
    logic signed [5:0] w01, w23;
    logic signed [6:0] w_intermediate;

    always_comb begin
        predict_offchip = 1'b0;

        w01 = w0 + w1;
        w23 = w2 + w3;
        w_intermediate = w01 + w23;
        w_sigma = w_intermediate + w4;
        
        if (w_sigma > TAU_ACT) begin
            predict_offchip = 1'b1;
        end
    end 

endmodule