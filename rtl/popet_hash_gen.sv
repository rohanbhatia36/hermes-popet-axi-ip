`timescale 1ns/1ps

module popet_hash_gen #(
    parameter int PC_WIDTH      = 64,
    parameter int ADDR_WIDTH    = 64,
    parameter int INDEX_1_WIDTH = 8,
    parameter int INDEX_2_WIDTH = 8,
    parameter int INDEX_3_WIDTH = 8,
    parameter int INDEX_4_WIDTH = 8,
    parameter int INDEX_5_WIDTH = 8
) (
    input  logic [PC_WIDTH-1:0]      instruction_pc, prev_pc_1, prev_pc_2, prev_pc_3, prev_pc_4,
    input  logic [ADDR_WIDTH-1:0]    memory_address,
    input  logic                     first_access_hint,
    output logic [INDEX_1_WIDTH-1:0] index_1,
    output logic [INDEX_2_WIDTH-1:0] index_2,
    output logic [INDEX_3_WIDTH-1:0] index_3,
    output logic [INDEX_4_WIDTH-1:0] index_4,
    output logic [INDEX_5_WIDTH-1:0] index_5
);

    assign index_1 = (instruction_pc ^ memory_address[11:6]); //PC ^ cacheline offset
    assign index_2 = (instruction_pc ^ memory_address[5:0]); //PC ^ cacheline byte offset
    assign index_3 = (instruction_pc << 1) + (INDEX_3_WIDTH'(first_access_hint) << (INDEX_3_WIDTH - 1)); //PC + first access
    assign index_4 = (memory_address[11:6] << 1) + (INDEX_4_WIDTH'(first_access_hint) << (INDEX_3_WIDTH - 1)); //cacheline offset + first access
    assign index_5 = (instruction_pc ^ (prev_pc_1 << 1) ^ (prev_pc_2 << 2) ^ (prev_pc_3 << 3)); //load last 4 PCs

endmodule