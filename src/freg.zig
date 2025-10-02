const std = @import("std");

pub const Nfa = struct {
    states: []const State,

    pub const State = struct {
        transitions: []const Transition,
        final: bool,
    };

    pub const Transition = struct {
        symbol: u8,
        state: u32,
    };

    pub fn toDfa(comptime nfa: Nfa) Dfa {
        @setEvalBranchQuota(100000);
        comptime std.debug.assert(nfa.states.len > 0);

        var entry_state_set: std.StaticBitSet(nfa.states.len) = .initEmpty();
        entry_state_set.set(0);
        comptime var subsets: []const std.StaticBitSet(nfa.states.len) = &.{entry_state_set};
        comptime var dfa_states: []const Dfa.State = &.{undefined};

        comptime var i: comptime_int = 0;
        while (i < subsets.len) : (i += 1) {
            std.debug.assert(dfa_states.len == subsets.len);

            comptime var final = false;
            for (nfa.states, 0..) |nfa_state, bit| {
                if (subsets[i].isSet(bit)) {
                    if (nfa_state.final) final = true;
                }
            }

            comptime var dfa_transitions: [256]?u32 = [1]?u32{null} ** 256;

            for (0..256) |symbol| {
                comptime var destination = std.StaticBitSet(nfa.states.len).initEmpty();
                for (nfa.states, 0..) |nfa_state, nfa_state_idx| {
                    if (subsets[i].isSet(nfa_state_idx)) {
                        for (nfa_state.transitions) |transition| {
                            if (transition.symbol == symbol) {
                                destination.set(transition.state);
                            }
                        }
                    }
                }

                var duplicate_subset = destination.count() == 0;
                var dest_subset_idx: comptime_int = undefined;
                for (subsets, 0..) |subset, subset_i| {
                    if (destination.eql(subset)) {
                        duplicate_subset = true;
                        dest_subset_idx = subset_i;
                    }
                }

                if (!duplicate_subset) {
                    dest_subset_idx = subsets.len;
                    subsets = subsets ++ .{destination};
                    dfa_states = dfa_states ++ .{undefined};
                }

                for (0..nfa.states.len) |nfa_state_idx| {
                    if (destination.isSet(nfa_state_idx)) {
                        dfa_transitions[symbol] = dest_subset_idx;
                    }
                }
            }

            dfa_states = dfa_states[0..i] ++ .{Dfa.State{
                .transitions = dfa_transitions,
                .final = final,
            }} ++ dfa_states[i + 1 ..];
        }

        return .{ .states = dfa_states };
    }
};

pub const Dfa = struct {
    states: []const State,

    pub const State = struct {
        transitions: [256]?u32 = [1]?u32{null} ** 256,
        final: bool = false,
    };

    pub fn match(comptime dfa: Dfa, word: []const u8) bool {
        var rest = word;
        var state: u32 = 0;
        while (rest.len > 0) {
            state = dfa.states[state].transitions[rest[0]] orelse return false;
            rest = rest[1..];
        }

        return dfa.states[state].final;
    }
};

test {
    const nfa: Nfa = .{ .states = &.{
        .{ .transitions = &.{
            .{ .symbol = 'a', .state = 0 },
            .{ .symbol = 'b', .state = 0 },
            .{ .symbol = 'b', .state = 1 },
        }, .final = false },
        .{ .transitions = &.{}, .final = true },
    } };

    const dfa = comptime nfa.toDfa();

    try std.testing.expect(!dfa.match(""));
    try std.testing.expect(!dfa.match("a"));
    try std.testing.expect(dfa.match("b"));
    try std.testing.expect(!dfa.match("aa"));
    try std.testing.expect(dfa.match("ab"));
    try std.testing.expect(!dfa.match("ba"));
    try std.testing.expect(dfa.match("bb"));
    try std.testing.expect(!dfa.match("c"));
}
