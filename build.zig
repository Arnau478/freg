const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});

    const freg_mod = b.addModule("freg", .{
        .root_source_file = b.path("src/freg.zig"),
        .target = target,
    });

    const freg_tests = b.addTest(.{
        .root_module = freg_mod,
    });

    const run_freg_tests = b.addRunArtifact(freg_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_freg_tests.step);
}
