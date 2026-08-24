`timescale 1ns/1ps

module tb_popet_hash_gen;

    localparam int PC_WIDTH      = 64;
    localparam int ADDR_WIDTH    = 64;
    localparam int INDEX_1_WIDTH = 8;
    localparam int INDEX_2_WIDTH = 8;
    localparam int INDEX_3_WIDTH = 8;
    localparam int INDEX_4_WIDTH = 8;
    localparam int INDEX_5_WIDTH = 8;

    logic [PC_WIDTH-1:0]      instruction_pc, prev_pc_1, prev_pc_2, prev_pc_3, prev_pc_4;
    logic [ADDR_WIDTH-1:0]    memory_address;
    logic                     first_access_hint;
    logic [INDEX_1_WIDTH-1:0] index_1;
    logic [INDEX_2_WIDTH-1:0] index_2;
    logic [INDEX_3_WIDTH-1:0] index_3;
    logic [INDEX_4_WIDTH-1:0] index_4;
    logic [INDEX_5_WIDTH-1:0] index_5;

    popet_hash_gen #(
        .PC_WIDTH(PC_WIDTH), .ADDR_WIDTH(ADDR_WIDTH),
        .INDEX_1_WIDTH(INDEX_1_WIDTH), .INDEX_2_WIDTH(INDEX_2_WIDTH), .INDEX_3_WIDTH(INDEX_3_WIDTH), .INDEX_4_WIDTH(INDEX_4_WIDTH), .INDEX_5_WIDTH(INDEX_5_WIDTH)
    ) dut (
        .instruction_pc(instruction_pc), .prev_pc_1(prev_pc_1), .prev_pc_2(prev_pc_2), .prev_pc_3(prev_pc_3), .prev_pc_4(prev_pc_4),
        .memory_address(memory_address),
        .first_access_hint(first_access_hint),
        .index_1(index_1), .index_2(index_2), .index_3(index_3), .index_4(index_4), .index_5(index_5)
    );

    int err_count = 0;

    task automatic check_result(input string test_name);
        logic [INDEX_1_WIDTH-1:0] exp_index_1;
        logic [INDEX_2_WIDTH-1:0] exp_index_2;
        logic [INDEX_3_WIDTH-1:0] exp_index_3;
        logic [INDEX_4_WIDTH-1:0] exp_index_4;
        logic [INDEX_5_WIDTH-1:0] exp_index_5;

        //expected values calculation
        exp_index_1 = (instruction_pc ^ memory_address[11:6]); //PC ^ cacheline offset
        exp_index_2 = (instruction_pc ^ memory_address[5:0]); //PC ^ cacheline byte offset
        exp_index_3 = (instruction_pc << 1) + (INDEX_3_WIDTH'(first_access_hint) << (INDEX_3_WIDTH - 1)); //PC + first access
        exp_index_4 = (memory_address[11:6] << 1) + (INDEX_4_WIDTH'(first_access_hint) << (INDEX_4_WIDTH - 1)); //cacheline offset + first access
        exp_index_5 = (instruction_pc ^ (prev_pc_1 << 1) ^ (prev_pc_2 << 2) ^ (prev_pc_3 << 3)); //load last 4 PCs

        #1;

        //comparison
        if (index_1 !== exp_index_1 || index_2 !== exp_index_2 || index_3 !== exp_index_3 || index_4 !== exp_index_4 || index_5 !== exp_index_5) begin
            $error("[FAIL] %s | Inputs: instruction_pc = %0d, prev_pc_1 = %0d, prev_pc_2 = %0d, prev_pc_3 = %0d, prev_pc_4 = %0d, memory_address = %0d, first_access_hint = %0d | Exp: exp_index_1 = %0d, exp_index_2 = %0d, exp_index_3 = %0d, exp_index_4 = %0d, exp_index_5 = %0d | Got: index_1 = %0d, index_2 = %0d, index_3 = %0d, index_4 = %0d, index_5 = %0d",
                test_name, instruction_pc, prev_pc_1, prev_pc_2, prev_pc_3, prev_pc_4, memory_address, first_access_hint, exp_index_1, exp_index_2, exp_index_3, exp_index_4, exp_index_5, index_1, index_2, index_3, index_4, index_5);
            err_count++;
        end else begin
            $display("[PASS] %s | Exp: exp_index_1 = %0d, exp_index_2 = %0d, exp_index_3 = %0d, exp_index_4 = %0d, exp_index_5 = %0d | Got: index_1 = %0d, index_2 = %0d, index_3 = %0d, index_4 = %0d, index_5 = %0d", test_name, exp_index_1, exp_index_2, exp_index_3, exp_index_4, exp_index_5, index_1, index_2, index_3, index_4, index_5);
        end
    endtask

    initial begin
        //waveform setup for EPWave
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_popet_hash_gen);

        $display("Edge Case Tests");

        //test 1: all zeros
        instruction_pc    = 64'b0;
        memory_address    = 64'h0;
        prev_pc_1         = 64'h0;
        prev_pc_2         = 64'h0;
        prev_pc_3         = 64'h0;
        prev_pc_4         = 64'h0;
        first_access_hint = 1'b0;
        check_result("All Zeros");

        //test 2: hint toggle with zero PC/address (validates MSB shifting)
        first_access_hint = 1'b1;
        check_result("First Access Hint = 1 (Zero base)");

        //test 3: byte offset isolation (addr[5:0] = 0x3F, line offset = 0)
        instruction_pc    = 64'h0;
        memory_address    = 64'h0000_0000_0000_003F;
        first_access_hint = 1'b0;
        check_result("Byte Offset 0x3F Isolation");

        //test 4: cacheline offset isolation (addr[11:6] = 0x15, byte offset = 0)
        memory_address    = (64'h15 << 6); //addr[11:6] = 0x15
        check_result("Cacheline Offset 0x15 Isolation");

        //test 5: Ppage address masking (verify upper bits don't leak into hashes)
        memory_address    = 64'hFFFF_FFFF_FFFF_0000;
        instruction_pc    = 64'h0;
        check_result("Upper Address Don't-Care Masking");

        //test 6: path history shift stages
        instruction_pc    = 64'h1;
        prev_pc_1         = 64'h1; //shifted << 1 -> 0x2
        prev_pc_2         = 64'h1; //shifted << 2 -> 0x4
        prev_pc_3         = 64'h1; //shifted << 3 -> 0x8
        memory_address    = 64'h0;
        check_result("History Shifted XOR Alignment");

        $display("Randomized Test Cases");
        for (int i = 1; i <= 100; i++) begin
            instruction_pc    = {$urandom(), $urandom()};
            memory_address    = {$urandom(), $urandom()};
            prev_pc_1         = {$urandom(), $urandom()};
            prev_pc_2         = {$urandom(), $urandom()};
            prev_pc_3         = {$urandom(), $urandom()};
            prev_pc_4         = {$urandom(), $urandom()};
            first_access_hint = $urandom_range(0, 1);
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