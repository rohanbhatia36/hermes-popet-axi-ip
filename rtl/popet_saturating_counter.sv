`timescale 1ns/1ps

module popet_saturating_counter #(
    parameter logic signed [4:0] MAX_WEIGHT = 5'sd15,
    parameter logic signed [4:0] MIN_WEIGHT = -5'sd16
) (
    input  logic signed [4:0] weight_in,
    input  logic              train_enable, actual_outcome,
    output logic signed [4:0] weight_out
);

    always_comb begin
        weight_out = weight_in;
        
        if (train_enable) begin
            if (actual_outcome) begin
                if (weight_in < MAX_WEIGHT) begin
                    weight_out = weight_in + 5'sd1;
                end
            end
            else begin
                if (weight_in > MIN_WEIGHT) begin
                    weight_out = weight_in - 5'sd1;
                end
            end
        end
    end 

endmodule