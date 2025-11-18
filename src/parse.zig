const std = @import("std");

// A small, dependency-free JSON pretty-printer that formats an input JSON
// byte-slice into a more readable, indented form. It does not fully validate
// JSON but it respects string boundaries and escapes so quoted content
// remains intact.

// (removed ArrayList-based helper)

pub fn prettify(json: []const u8, indent_size: usize, allocator: *std.mem.Allocator) ![]u8 {
    // Allocate a buffer large enough for typical expansion during prettify.
    // We conservatively allow up to 4x the input length.
    const max_len = json.len * 4 + 16;
    var buf = try allocator.alloc(u8, max_len);
    var write: usize = 0;

    var depth: usize = 0;
    var in_string: bool = false;
    var escape: bool = false;
    var prev_was_newline: bool = true;

    // local helper to push a byte

    for (json) |c| {
        const uc = c;
        if (in_string) {
            // Inside a JSON string: copy bytes verbatim but handle escape state
            buf[write] = uc;
            write += 1;
            if (escape) {
                escape = false;
            } else if (c == '\\') {
                escape = true;
            } else if (c == '"') {
                in_string = false;
            }
            prev_was_newline = false;
            continue;
        }

        // Not in a string
        if (c == '"') {
            in_string = true;
            buf[write] = uc;
            write += 1;
            prev_was_newline = false;
            continue;
        }

        if (c == '{' or c == '[') {
            buf[write] = uc;
            write += 1;
            depth += 1;
            buf[write] = '\n';
            write += 1;
            // append indent
            var i: usize = 0;
            const total = depth * indent_size;
            while (i < total) : (i += 1) {
                buf[write] = ' ';
                write += 1;
            }
            prev_was_newline = true;
            continue;
        }

        if (c == '}' or c == ']') {
            // close: newline, indent one level less, then close
            if (!prev_was_newline) {
                buf[write] = '\n';
                write += 1;
            }
            if (depth > 0) depth -= 1;
            var i: usize = 0;
            const total = depth * indent_size;
            while (i < total) : (i += 1) {
                buf[write] = ' ';
                write += 1;
            }
            buf[write] = uc;
            write += 1;
            prev_was_newline = false;
            continue;
        }

        if (c == ',') {
            buf[write] = uc;
            write += 1;
            buf[write] = '\n';
            write += 1;
            var i: usize = 0;
            const total = depth * indent_size;
            while (i < total) : (i += 1) {
                buf[write] = ' ';
                write += 1;
            }
            prev_was_newline = true;
            continue;
        }

        if (c == ':') {
            buf[write] = uc;
            write += 1;
            buf[write] = ' ';
            write += 1;
            prev_was_newline = false;
            continue;
        }

        // Skip non-significant whitespace outside strings
        if (c == ' ' or c == '\t' or c == '\n' or c == '\r') {
            continue;
        }

        // Regular byte (part of a number, literal, or unquoted token)
        buf[write] = uc;
        write += 1;
        prev_was_newline = false;
    }

    // shrink to the actual used size
    const result = try allocator.realloc(buf, write);
    return result;
}

pub fn parseJsonAndPrint(json: []const u8) !void {
    var allocator = std.heap.page_allocator;
    const formatted = try prettify(json, 2, &allocator);
    std.debug.print("{s}\n", .{formatted});
    // free formatted buffer (page allocator allows free)
    allocator.free(formatted);
}
