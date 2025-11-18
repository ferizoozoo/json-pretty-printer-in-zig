const std = @import("std");
const parse = @import("parse.zig");

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    var args = try std.process.ArgIterator.initWithAllocator(allocator);
    defer args.deinit();
    _ = args.next(); // skip executable name

    if (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) {
            std.debug.print("Usage: jsonpp <json-string>\nPrints pretty JSON passed as a single argument.\n", .{});
            return;
        }

        // treat argument as JSON string
        try parse.parseJsonAndPrint(arg);
        return;
    }

    // No arg provided: read from stdin
    const stdin_file = std.fs.File.stdin();
    var cap: usize = 4096;
    var buf = try allocator.alloc(u8, cap);
    var len: usize = 0;
    var tmp: [1024]u8 = undefined;
    while (true) {
        const n = try stdin_file.read(tmp[0..]);
        if (n == 0) break;
        if (len + n > cap) {
            var newcap = cap * 2;
            while (newcap < len + n) newcap *= 2;
            buf = try allocator.realloc(buf, newcap);
            cap = newcap;
        }
        var j: usize = 0;
        while (j < n) : (j += 1) {
            buf[len + j] = tmp[j];
        }
        len += n;
    }
    const input = try allocator.realloc(buf, len);
    defer allocator.free(input);
    try parse.parseJsonAndPrint(input);
}
