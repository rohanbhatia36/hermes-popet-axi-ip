`timescale 1ns/1ps

module tb_popet_saturating_counter;

    localparam logic signed [4:0] MAX_WEIGHT = 5'sd15;
    localparam logic signed [4:0] MIN_WEIGHT = -5'sd16;

    logic signed [4:0] weight_in;
    logic              train_enable, actual_outcome;
    logic signed [4:0] weight_out;

    popet_saturating_counter #(
        .MAX_WEIGHT(MAX_WEIGHT),
        .MIN_WEIGHT(MIN_WEIGHT)
    ) dut (
        .weight_in(weight_in),
        .train_enable(train_enable), .actual_outcome(actual_outcome),
        .weight_out(weight_out)
    );

    int err_count = 0;

    task automatic check_result(input string test_name);
        logic signed [4:0] exp_weight_out = weight_in;

        //expected values calculation
         if (train_enable) begin
            if (actual_outcome) begin
                if (weight_in < MAX_WEIGHT) begin
                    exp_weight_out = weight_in + 5'sd1;
                end
            end
            else begin
                if (weight_in > MIN_WEIGHT) begin
                    exp_weight_out = weight_in - 5'sd1;
                end
            end
        end

        #1;

        //comparison
        if (weight_out !== exp_weight_out) begin
            $error("[FAIL] %s | Inputs: weight_in = %0d, train_enable = %0d, actual_outcome = %0d | Exp: exp_weight_out = %0d | Got: weight_out = %0d",
                test_name, weight_in, train_enable, actual_outcome, exp_weight_out, weight_out);
            err_count++;
        end else begin
            $display("[PASS] %s | exp_weight_out = %0d | weight_out = %0d", test_name, exp_weight_out, weight_out);
        end
    endtask

    initial begin
        //waveform setup for EPWave
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_popet_saturating_counter);

        $display("Edge Case Tests");

        //test 1: no training enabled
        weight_in = 5'sd13; train_enable = 5'sd0; actual_outcome = 5'sd1;
        check_result("No Training Enabled");

        //test 2: too far below threshold
        weight_in = -5'sd16; train_enable = 5'sd1; actual_outcome = 5'sd1;
        check_result("Too Far Below Threshold (-16)");

        //test 3: too far above threshold
        weight_in = 5'sd15; train_enable = 5'sd1; actual_outcome = 5'sd1;
        check_result("Too Far Above Threshold (15)");

        //test 4: hits cache
        weight_in = 5'sd13; train_enable = 5'sd1; actual_outcome = 5'sd0;
        check_result("Hits Cache");

        //test 5: hits dram
        weight_in = -5'sd13; train_enable = 5'sd1; actual_outcome = 5'sd1;
        check_result("Hits DRAM");

        $display("Randomized Test Cases");
        for (int i = 1; i <= 100; i++) begin
            weight_in = $signed($urandom_range(0, 31) - 16);
            train_enable = $urandom_range(0, 1);
            actual_outcome = $urandom_range(0, 1);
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