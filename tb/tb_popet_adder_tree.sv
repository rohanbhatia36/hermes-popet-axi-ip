`timescale 1ns/1ps

module tb_popet_adder_tree;

    localparam logic signed [7:0] TAU_ACT = -8'sd18;
    
    logic signed [4:0] w0, w1, w2, w3, w4;
    logic signed [7:0] w_sigma;
    logic              predict_offchip;

    popet_adder_tree #(
        .TAU_ACT(TAU_ACT)
    ) dut (
        .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4),
        .w_sigma(w_sigma),
        .predict_offchip(predict_offchip)
    );

    int err_count = 0;

    task automatic check_result(input string test_name);
        logic signed [7:0] exp_sigma;
        logic exp_predict;

        //expected values calculation
        exp_sigma = w0 + w1 + w2 + w3 + w4;
        exp_predict = (exp_sigma > TAU_ACT);

        #1;

        //comparison
        if (w_sigma !== exp_sigma || predict_offchip !== exp_predict) begin
            $error("[FAIL] %s | Inputs: w0 = %0d, w1 = %0d, w2 = %0d, w3 = %0d, w4 = %0d | Exp: sigma = %0d, pred = %0b | Got: sigma = %0d, pred = %0b",
                test_name, w0, w1, w2, w3, w4, exp_sigma, exp_predict, w_sigma, predict_offchip);
            err_count++;
        end else begin
            $display("[PASS] %s | Sum = %0d | Predict = %0b", test_name, w_sigma, predict_offchip);
        end
    endtask

    initial begin
        //waveform setup for EPWave
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_popet_adder_tree);

        $display("Edge Case Tests");

        //test 1: all zeros
        w0 = 5'sd0; w1 = 5'sd0; w2 = 5'sd0; w3 = 5'sd0; w4 = 5'sd0;
        check_result("All Zeros");

        //test 2: min values
        w0 = -5'sd16; w1 = -5'sd16; w2 = -5'sd16; w3 = -5'sd16; w4 = -5'sd16;
        check_result("Max Negative Saturation (-80)");

        //test 3: max values
        w0 = 5'sd15; w1 = 5'sd15; w2 = 5'sd15; w3 = 5'sd15; w4 = 5'sd15;
        check_result("Max Positive Saturation (+75)");

        //test 4: threshold boundary exactly
        w0 = -5'sd10; w1 = -5'sd8; w2 = 5'sd0; w3 = 5'sd0; w4 = 5'sd0;
        check_result("Threshold Boundary Exact (-18)");

        //test 5: threshold boundary one above to predict output of 1
        w0 = -5'sd10; w1 = -5'sd7; w2 = 5'sd0; w3 = 5'sd0; w4 = 5'sd0;
        check_result("Threshold Boundary Above (-17)");

        $display("Randomized Test Cases");
        for (int i = 1; i <= 100; i++) begin
            w0 = $signed($urandom_range(0, 31) - 16);
            w1 = $signed($urandom_range(0, 31) - 16);
            w2 = $signed($urandom_range(0, 31) - 16);
            w3 = $signed($urandom_range(0, 31) - 16);
            w4 = $signed($urandom_range(0, 31) - 16);
            check_result($sformatf("Random test case #%0d", i));
        end

        $display("\n==========================================");
        if (err_count == 0) begin
            $display("ALL TESTS PASSED (0 Errors)");
        end else begin
            $display("TEST FAILED WITH %0d ERRORS", err_count);
        end
        $display("==========================================\n");

        $finish;
    end

endmodule