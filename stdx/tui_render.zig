const std = @import("std");
const assert = std.debug.assert;

pub const grapheme_byte_count_max: usize = 16;

const blank_grapheme_bytes: [grapheme_byte_count_max]u8 = blk: {
    var bytes: [grapheme_byte_count_max]u8 = @splat(0);
    bytes[0] = ' ';
    break :blk bytes;
};

const covered_cell: Cell = .{
    .grapheme_bytes = @splat(0),
    .grapheme_len = 0,
    .width = 0,
    .style = .{},
};

pub const Color = union(enum) {
    default,
    index: u8,
    rgb: [3]u8,

    pub fn eql(self: Color, other: Color) bool {
        return switch (self) {
            .default => switch (other) {
                .default => true,
                else => false,
            },
            .index => |self_index| switch (other) {
                .index => |other_index| self_index == other_index,
                else => false,
            },
            .rgb => |self_rgb| switch (other) {
                .rgb => |other_rgb| self_rgb[0] == other_rgb[0] and
                    self_rgb[1] == other_rgb[1] and
                    self_rgb[2] == other_rgb[2],
                else => false,
            },
        };
    }
};

pub const Style = struct {
    fg: Color = .default,
    bg: Color = .default,
    bold: bool = false,
    dim: bool = false,
    italic: bool = false,
    underline: bool = false,
    reverse: bool = false,
    strike: bool = false,

    pub fn eql(self: Style, other: Style) bool {
        return self.bold == other.bold and
            self.dim == other.dim and
            self.italic == other.italic and
            self.underline == other.underline and
            self.reverse == other.reverse and
            self.strike == other.strike and
            self.fg.eql(other.fg) and
            self.bg.eql(other.bg);
    }
};

pub const Cell = struct {
    grapheme_bytes: [grapheme_byte_count_max]u8 = blank_grapheme_bytes,
    grapheme_len: u8 = 1,
    width: u8 = 1,
    style: Style = .{},

    pub const blank: Cell = .{};

    pub fn init(grapheme_text: []const u8) Cell {
        return initStyled(grapheme_text, .{});
    }

    pub fn initStyled(grapheme_text: []const u8, style: Style) Cell {
        var cell: Cell = .{};
        cell.setGrapheme(grapheme_text);
        cell.style = style;
        return cell;
    }

    pub fn grapheme(self: *const Cell) []const u8 {
        const length = @min(@as(usize, self.grapheme_len), grapheme_byte_count_max);
        return self.grapheme_bytes[0..length];
    }

    pub fn setGrapheme(self: *Cell, grapheme_text: []const u8) void {
        var index: usize = 0;
        var length: usize = 0;
        while (index < grapheme_text.len and length < grapheme_byte_count_max) {
            const first_byte = grapheme_text[index];
            if (first_byte < 0x80) {
                self.grapheme_bytes[length] = if (isControlByte(first_byte)) '?' else first_byte;
                length += 1;
                index += 1;
                continue;
            }
            const sequence_len = std.unicode.utf8ByteSequenceLength(first_byte) catch {
                self.grapheme_bytes[length] = '?';
                length += 1;
                index += 1;
                continue;
            };
            const byte_count: usize = sequence_len;
            if (index + byte_count > grapheme_text.len) {
                self.grapheme_bytes[length] = '?';
                length += 1;
                break;
            }
            const codepoint = std.unicode.utf8Decode(grapheme_text[index..][0..byte_count]) catch {
                self.grapheme_bytes[length] = '?';
                length += 1;
                index += 1;
                continue;
            };
            if (isControlCodepoint(codepoint)) {
                self.grapheme_bytes[length] = '?';
                length += 1;
                index += byte_count;
                continue;
            }
            if (length + byte_count > grapheme_byte_count_max) break;
            @memcpy(self.grapheme_bytes[length..][0..byte_count], grapheme_text[index..][0..byte_count]);
            length += byte_count;
            index += byte_count;
        }
        if (length == 0) {
            self.grapheme_bytes[0] = ' ';
            length = 1;
        }
        self.grapheme_len = @intCast(length);
        self.width = graphemeWidth(self.grapheme_bytes[0..length]);
    }
};

pub const Size = struct {
    cols: u16,
    rows: u16,
};

pub const Rect = struct {
    col: u16,
    row: u16,
    width: u16,
    height: u16,
};

pub const Grid = struct {
    cols: u16,
    rows: u16,
    cells: []Cell,

    pub fn clear(self: *Grid) void {
        @memset(self.cells, Cell.blank);
    }

    pub fn setCell(self: *Grid, col: u16, row: u16, cell: Cell) void {
        if (col >= self.cols or row >= self.rows) return;
        var normalized = cell;
        if (normalized.width == 0) normalized.width = 1;
        if (normalized.width > 2) normalized.width = 2;
        const index = @as(usize, row) * self.cols + col;
        if (normalized.width == 2 and col + 1 >= self.cols) {
            self.cells[index] = Cell.initStyled(" ", normalized.style);
            return;
        }
        self.cells[index] = normalized;
    }

    pub fn getCell(self: *const Grid, col: u16, row: u16) ?*const Cell {
        if (col >= self.cols or row >= self.rows) return null;
        return &self.cells[@as(usize, row) * self.cols + col];
    }

    pub fn fillRect(self: *Grid, rect: Rect, cell: Cell) void {
        const clipped = clipRect(rect, self.cols, self.rows) orelse return;
        var row_index: u16 = clipped.row;
        const row_end = clipped.row + clipped.height;
        while (row_index < row_end) : (row_index += 1) {
            const start = @as(usize, row_index) * self.cols + clipped.col;
            @memset(self.cells[start .. start + clipped.width], cell);
        }
    }

    pub fn drawGrid(self: *Grid, rect: Rect, source: *const Grid) void {
        const clipped = clipRect(rect, self.cols, self.rows) orelse return;
        var source_row: u16 = 0;
        while (source_row < source.rows and source_row < clipped.height) : (source_row += 1) {
            var source_col: u16 = 0;
            while (source_col < source.cols and source_col < clipped.width) : (source_col += 1) {
                const cell = source.cells[@as(usize, source_row) * source.cols + source_col];
                const target_cell: Cell = if (cell.width == 2 and source_col + 1 >= clipped.width)
                    Cell.initStyled(" ", cell.style)
                else
                    cell;
                self.setCell(clipped.col + source_col, clipped.row + source_row, target_cell);
            }
        }
    }

    pub fn drawText(self: *Grid, rect: Rect, text: []const u8, style: Style) void {
        const clipped = clipRect(rect, self.cols, self.rows) orelse return;
        var row_offset: u16 = 0;
        var col_offset: u16 = 0;
        var index: usize = 0;
        while (index < text.len) {
            if (text[index] == '\n' or text[index] == '\r') {
                if (text[index] == '\r' and index + 1 < text.len and text[index + 1] == '\n') {
                    index += 2;
                } else {
                    index += 1;
                }
                row_offset +|= 1;
                col_offset = 0;
                if (row_offset >= clipped.height) return;
                continue;
            }
            const slice = nextGrapheme(text, index);
            if (slice.len == 0) break;
            index += slice.len;
            var cell = Cell.initStyled(slice, style);
            if (cell.width > clipped.width) {
                cell = Cell.initStyled(" ", style);
            }
            if (col_offset > 0 and @as(u32, col_offset) + cell.width > clipped.width) {
                row_offset +|= 1;
                col_offset = 0;
                if (row_offset >= clipped.height) return;
            }
            self.setCell(clipped.col + col_offset, clipped.row + row_offset, cell);
            col_offset +|= @intCast(cell.width);
        }
    }
};

pub const Options = struct {
    sync_output: bool = true,
    hide_cursor: bool = true,
    output_byte_count_max: ?usize = null,
    grid_size_max: ?Size = null,
};

pub const RenderStats = struct {
    changed: bool = false,
    full_redraw: bool = false,
    cell_count_changed: u32 = 0,
    row_count_changed: u32 = 0,
    byte_count: u64 = 0,
};

const OutputBuffer = struct {
    allocator: std.mem.Allocator,
    fixed_bytes: ?[]u8 = null,
    fixed_writer: std.Io.Writer = undefined,
    allocating: std.Io.Writer.Allocating = undefined,

    fn init(allocator: std.mem.Allocator, byte_count_max: ?usize) !OutputBuffer {
        if (byte_count_max) |max_bytes| {
            const bytes = try allocator.alloc(u8, max_bytes);
            return .{
                .allocator = allocator,
                .fixed_bytes = bytes,
                .fixed_writer = std.Io.Writer.fixed(bytes),
            };
        }
        return .{
            .allocator = allocator,
            .allocating = std.Io.Writer.Allocating.init(allocator),
        };
    }

    fn deinit(self: *OutputBuffer) void {
        if (self.fixed_bytes) |bytes| {
            self.allocator.free(bytes);
        } else {
            self.allocating.deinit();
        }
    }

    fn beginOutput(self: *OutputBuffer) *std.Io.Writer {
        if (self.fixed_bytes) |bytes| {
            self.fixed_writer = std.Io.Writer.fixed(bytes);
            return &self.fixed_writer;
        }
        self.allocating.clearRetainingCapacity();
        return &self.allocating.writer;
    }

    fn outputBytes(self: *OutputBuffer) []const u8 {
        if (self.fixed_bytes != null) return self.fixed_writer.buffered();
        return self.allocating.written();
    }
};

pub const Renderer = struct {
    allocator: std.mem.Allocator,
    back_grid: Grid,
    front_grid: Grid,
    back_storage: []Cell,
    front_storage: []Cell,
    grid_size_max: ?Size,
    options: Options,
    output: OutputBuffer,
    front_grid_valid: bool = false,
    cursor_row: u16 = 0,
    cursor_col: u16 = 0,
    cursor_known: bool = false,
    cursor_hidden: bool = false,
    style_current: Style = .{},
    style_known: bool = false,

    pub fn init(allocator: std.mem.Allocator, size: Size, options: Options) !Renderer {
        const size_max = options.grid_size_max orelse size;
        if (size.cols > size_max.cols or size.rows > size_max.rows) {
            return error.SizeExceedsCapacity;
        }
        const active_cell_count: usize = @as(usize, size.cols) * size.rows;
        const storage_cell_count: usize = @as(usize, size_max.cols) * size_max.rows;
        const back_storage = try allocator.alloc(Cell, storage_cell_count);
        errdefer allocator.free(back_storage);
        const front_storage = try allocator.alloc(Cell, storage_cell_count);
        errdefer allocator.free(front_storage);
        @memset(back_storage, Cell.blank);
        @memset(front_storage, Cell.blank);
        var output = try OutputBuffer.init(allocator, options.output_byte_count_max);
        errdefer output.deinit();
        return .{
            .allocator = allocator,
            .back_grid = .{
                .cols = size.cols,
                .rows = size.rows,
                .cells = back_storage[0..active_cell_count],
            },
            .front_grid = .{
                .cols = size.cols,
                .rows = size.rows,
                .cells = front_storage[0..active_cell_count],
            },
            .back_storage = back_storage,
            .front_storage = front_storage,
            .grid_size_max = options.grid_size_max,
            .options = options,
            .output = output,
        };
    }

    pub fn deinit(self: *Renderer) void {
        self.allocator.free(self.back_storage);
        self.allocator.free(self.front_storage);
        self.output.deinit();
        self.* = undefined;
    }

    pub fn frame(self: *Renderer) *Grid {
        self.back_grid.clear();
        return &self.back_grid;
    }

    pub fn grid(self: *Renderer) *Grid {
        return &self.back_grid;
    }

    pub fn resize(self: *Renderer, size: Size) !void {
        if (size.cols == self.back_grid.cols and size.rows == self.back_grid.rows) return;
        if (self.grid_size_max) |size_max| {
            if (size.cols > size_max.cols or size.rows > size_max.rows) {
                return error.SizeExceedsCapacity;
            }
            const cell_count: usize = @as(usize, size.cols) * size.rows;
            self.back_grid = .{
                .cols = size.cols,
                .rows = size.rows,
                .cells = self.back_storage[0..cell_count],
            };
            self.front_grid = .{
                .cols = size.cols,
                .rows = size.rows,
                .cells = self.front_storage[0..cell_count],
            };
            @memset(self.back_grid.cells, Cell.blank);
            @memset(self.front_grid.cells, Cell.blank);
            self.invalidate();
            return;
        }
        const cell_count: usize = @as(usize, size.cols) * size.rows;
        const back_storage = try self.allocator.alloc(Cell, cell_count);
        errdefer self.allocator.free(back_storage);
        const front_storage = try self.allocator.alloc(Cell, cell_count);
        errdefer self.allocator.free(front_storage);
        @memset(back_storage, Cell.blank);
        @memset(front_storage, Cell.blank);
        self.allocator.free(self.back_storage);
        self.allocator.free(self.front_storage);
        self.back_storage = back_storage;
        self.front_storage = front_storage;
        self.back_grid = .{ .cols = size.cols, .rows = size.rows, .cells = back_storage };
        self.front_grid = .{ .cols = size.cols, .rows = size.rows, .cells = front_storage };
        self.invalidate();
    }

    pub fn invalidate(self: *Renderer) void {
        self.front_grid_valid = false;
        self.cursor_known = false;
        self.cursor_hidden = false;
        self.style_known = false;
    }

    pub fn render(self: *Renderer, writer: *std.Io.Writer) !RenderStats {
        const stats = self.prepare() catch |err| {
            self.invalidate();
            return err;
        };
        if (stats.changed) {
            writer.writeAll(self.output.outputBytes()) catch |err| {
                self.invalidate();
                return err;
            };
        }
        return stats;
    }

    fn prepare(self: *Renderer) !RenderStats {
        const out = self.output.beginOutput();
        var stats = try self.prepareFrame(out);
        stats.byte_count = @intCast(self.output.outputBytes().len);
        self.front_grid_valid = true;
        return stats;
    }

    fn prepareFrame(self: *Renderer, out: *std.Io.Writer) !RenderStats {
        var stats: RenderStats = .{};
        var frame_started = false;
        if (!self.front_grid_valid) {
            try self.startFrame(out, &stats);
            frame_started = true;
            stats.full_redraw = true;
        }
        var row_index: u16 = 0;
        while (row_index < self.back_grid.rows) : (row_index += 1) {
            if (try self.renderRow(out, row_index, &frame_started, &stats)) {
                stats.row_count_changed += 1;
            }
        }
        if (frame_started) {
            if (self.options.sync_output) try out.writeAll("\x1b[?2026l");
            stats.changed = true;
        }
        return stats;
    }

    fn startFrame(self: *Renderer, out: *std.Io.Writer, stats: *RenderStats) !void {
        if (self.options.sync_output) try out.writeAll("\x1b[?2026h");
        if (self.options.hide_cursor and !self.cursor_hidden) {
            try out.writeAll("\x1b[?25l");
            self.cursor_hidden = true;
        }
        if (!self.front_grid_valid) {
            try out.writeAll("\x1b[0m\x1b[2J\x1b[H");
            self.style_current = .{};
            self.style_known = true;
            self.cursor_row = 0;
            self.cursor_col = 0;
            self.cursor_known = true;
            @memset(self.front_grid.cells, Cell.blank);
            stats.full_redraw = true;
        }
        stats.changed = true;
    }

    fn renderRow(
        self: *Renderer,
        out: *std.Io.Writer,
        row_index: u16,
        frame_started: *bool,
        stats: *RenderStats,
    ) !bool {
        var row_changed = false;
        var col_index: u16 = 0;
        const cols = self.back_grid.cols;
        const row_offset = @as(usize, row_index) * cols;
        while (col_index < cols) {
            const cell_index = row_offset + col_index;
            const back_cell = &self.back_grid.cells[cell_index];
            const width: u16 = if (back_cell.width >= 2 and col_index + 1 < cols) 2 else 1;
            var normalized: Cell = undefined;
            var source_cell: *const Cell = back_cell;
            if (back_cell.width >= 2 and width == 1) {
                normalized = Cell.initStyled(" ", back_cell.style);
                source_cell = &normalized;
            }
            const front_cell = &self.front_grid.cells[cell_index];
            if (cellEql(source_cell, front_cell)) {
                col_index += width;
                continue;
            }
            if (!frame_started.*) {
                try self.startFrame(out, stats);
                frame_started.* = true;
            }
            try self.writeCell(out, col_index, row_index, source_cell, width);
            front_cell.* = source_cell.*;
            if (width == 2) {
                self.front_grid.cells[cell_index + 1] = covered_cell;
            }
            stats.cell_count_changed += 1;
            row_changed = true;
            col_index += width;
        }
        return row_changed;
    }

    fn writeCell(
        self: *Renderer,
        out: *std.Io.Writer,
        col: u16,
        row: u16,
        cell: *const Cell,
        width: u16,
    ) !void {
        try self.moveCursor(out, col, row);
        if (!self.style_known or !self.style_current.eql(cell.style)) {
            try writeStyle(out, cell.style);
            self.style_current = cell.style;
            self.style_known = true;
        }
        const grapheme_bytes = cell.grapheme();
        if (grapheme_bytes.len == 0) {
            try out.writeByte(' ');
        } else {
            try out.writeAll(grapheme_bytes);
        }
        self.cursor_row = row;
        if (@as(u32, col) + width >= self.back_grid.cols) {
            self.cursor_known = false;
        } else {
            self.cursor_col = col + width;
        }
    }

    fn moveCursor(self: *Renderer, out: *std.Io.Writer, col: u16, row: u16) !void {
        if (self.cursor_known and self.cursor_row == row) {
            if (self.cursor_col == col) return;
            if (self.cursor_col < col) {
                try out.print("\x1b[{d}C", .{col - self.cursor_col});
                self.cursor_col = col;
                return;
            }
        }
        try out.print("\x1b[{d};{d}H", .{ @as(u32, row) + 1, @as(u32, col) + 1 });
        self.cursor_row = row;
        self.cursor_col = col;
        self.cursor_known = true;
    }
};

pub const Constraint = struct {
    kind: Kind,
    min: u16 = 0,
    max: u16 = std.math.maxInt(u16),

    pub const Kind = union(enum) {
        length: u16,
        percent: u8,
        fill: u16,
    };

    pub fn fixed(size: u16) Constraint {
        return .{ .kind = .{ .length = size } };
    }

    pub fn percent(value: u8) Constraint {
        return .{ .kind = .{ .percent = value } };
    }

    pub fn fill(weight: u16) Constraint {
        return .{ .kind = .{ .fill = weight } };
    }

    pub fn withMin(self: Constraint, value: u16) Constraint {
        var result = self;
        result.min = value;
        return result;
    }

    pub fn withMax(self: Constraint, value: u16) Constraint {
        var result = self;
        result.max = value;
        return result;
    }
};

pub fn splitHorizontal(rect: Rect, constraints: []const Constraint, out: []Rect) []Rect {
    assert(constraints.len > 0 and out.len >= constraints.len);
    layoutSizes(rect.width, constraints, out);
    var offset: u16 = 0;
    for (out[0..constraints.len]) |*slot| {
        const size = slot.width;
        slot.* = .{
            .col = rect.col +| offset,
            .row = rect.row,
            .width = size,
            .height = rect.height,
        };
        offset +|= size;
    }
    return out[0..constraints.len];
}

pub fn splitVertical(rect: Rect, constraints: []const Constraint, out: []Rect) []Rect {
    assert(constraints.len > 0 and out.len >= constraints.len);
    layoutSizes(rect.height, constraints, out);
    var offset: u16 = 0;
    for (out[0..constraints.len]) |*slot| {
        const size = slot.width;
        slot.* = .{
            .col = rect.col,
            .row = rect.row +| offset,
            .width = rect.width,
            .height = size,
        };
        offset +|= size;
    }
    return out[0..constraints.len];
}

pub const SizeClass = enum {
    compact,
    medium,
    expanded,
};

pub const Breakpoints = struct {
    col_count_compact_max: u16 = 59,
    col_count_medium_max: u16 = 99,
};

pub fn sizeClass(cols: u16, breakpoints: Breakpoints) SizeClass {
    if (cols <= breakpoints.col_count_compact_max) return .compact;
    if (cols <= breakpoints.col_count_medium_max) return .medium;
    return .expanded;
}

fn layoutSizes(total: u16, constraints: []const Constraint, out: []Rect) void {
    for (constraints, 0..) |constraint, index| {
        assert(constraint.min <= constraint.max);
        out[index].width = 0;
    }
    var remaining: u16 = total;
    for (constraints, 0..) |constraint, index| {
        const desired: u16 = switch (constraint.kind) {
            .length => |value| value,
            .percent => |value| @intCast(@min(
                @as(u32, total) * value / 100,
                @as(u32, std.math.maxInt(u16)),
            )),
            .fill => continue,
        };
        const clamped = clampSize(desired, constraint);
        const size = @min(clamped, remaining);
        out[index].width = size;
        remaining -= size;
    }
    const fill_weight_sum = fillWeightSum(constraints);
    if (fill_weight_sum == 0 or remaining == 0) return;
    const fill_budget = remaining;
    var used_fill: u32 = 0;
    for (constraints, 0..) |constraint, index| {
        const weight = switch (constraint.kind) {
            .fill => |value| value,
            else => continue,
        };
        const share: u16 = @intCast(@as(u64, fill_budget) * weight / fill_weight_sum);
        var size = clampSize(share, constraint);
        if (used_fill + @as(u32, size) > fill_budget) {
            size = @intCast(@as(u32, fill_budget) - used_fill);
        }
        out[index].width = size;
        used_fill += size;
    }
    var leftover: u16 = @intCast(@as(u32, fill_budget) - used_fill);
    if (leftover == 0) return;
    var reverse_index = constraints.len;
    while (reverse_index > 0 and leftover > 0) {
        reverse_index -= 1;
        const constraint = constraints[reverse_index];
        if (std.meta.activeTag(constraint.kind) != .fill) continue;
        const current = out[reverse_index].width;
        const room = @min(constraint.max, fill_budget) -| current;
        const extra = @min(room, leftover);
        out[reverse_index].width = current + extra;
        leftover -= extra;
    }
}

fn fillWeightSum(constraints: []const Constraint) u64 {
    var total: u64 = 0;
    for (constraints) |constraint| {
        switch (constraint.kind) {
            .fill => |weight| total += weight,
            else => {},
        }
    }
    return total;
}

fn clampSize(size: u16, constraint: Constraint) u16 {
    if (size < constraint.min) return constraint.min;
    if (size > constraint.max) return constraint.max;
    return size;
}

fn clipRect(rect: Rect, cols: u16, rows: u16) ?Rect {
    if (rect.col >= cols or rect.row >= rows) return null;
    if (rect.width == 0 or rect.height == 0) return null;
    const col_end = @min(@as(u32, cols), @as(u32, rect.col) + rect.width);
    const row_end = @min(@as(u32, rows), @as(u32, rect.row) + rect.height);
    return .{
        .col = rect.col,
        .row = rect.row,
        .width = @intCast(col_end - rect.col),
        .height = @intCast(row_end - rect.row),
    };
}

fn cellEql(left: *const Cell, right: *const Cell) bool {
    if (left.width != right.width or left.grapheme_len != right.grapheme_len) return false;
    if (!left.style.eql(right.style)) return false;
    return std.mem.eql(u8, left.grapheme(), right.grapheme());
}

fn writeStyle(writer: *std.Io.Writer, style: Style) !void {
    try writer.writeAll("\x1b[0");
    if (style.bold) try writer.writeAll(";1");
    if (style.dim) try writer.writeAll(";2");
    if (style.italic) try writer.writeAll(";3");
    if (style.underline) try writer.writeAll(";4");
    if (style.reverse) try writer.writeAll(";7");
    if (style.strike) try writer.writeAll(";9");
    try writeColor(writer, style.fg, true);
    try writeColor(writer, style.bg, false);
    try writer.writeByte('m');
}

fn writeColor(writer: *std.Io.Writer, color: Color, is_foreground: bool) !void {
    switch (color) {
        .default => {},
        .index => |index| {
            if (index < 8) {
                const base: u16 = if (is_foreground) 30 else 40;
                try writer.print(";{d}", .{base + @as(u16, index)});
            } else if (index < 16) {
                const base: u16 = if (is_foreground) 90 else 100;
                try writer.print(";{d}", .{base + @as(u16, index - 8)});
            } else {
                const command: u8 = if (is_foreground) 38 else 48;
                try writer.print(";{d};5;{d}", .{ command, index });
            }
        },
        .rgb => |rgb| {
            const command: u8 = if (is_foreground) 38 else 48;
            try writer.print(";{d};2;{d};{d};{d}", .{ command, rgb[0], rgb[1], rgb[2] });
        },
    }
}

fn nextGrapheme(text: []const u8, start_index: usize) []const u8 {
    if (start_index >= text.len) return text[text.len..];
    var index = start_index;
    const first_byte = text[index];
    if (first_byte < 0x80) {
        index += 1;
    } else {
        const sequence_len = std.unicode.utf8ByteSequenceLength(first_byte) catch 1;
        const byte_count: usize = sequence_len;
        index = @min(text.len, index + byte_count);
    }
    while (index < text.len) {
        const byte = text[index];
        if (byte < 0x80) break;
        const sequence_len = std.unicode.utf8ByteSequenceLength(byte) catch break;
        const byte_count: usize = sequence_len;
        if (index + byte_count > text.len) break;
        const codepoint = std.unicode.utf8Decode(text[index..][0..byte_count]) catch break;
        if (codepointWidth(codepoint) != 0) break;
        index += byte_count;
    }
    return text[start_index..index];
}

const CodepointRange = struct {
    first: u21,
    last: u21,
};

const zero_width_ranges = [_]CodepointRange{
    .{ .first = 0x0300, .last = 0x036F },
    .{ .first = 0x0483, .last = 0x0489 },
    .{ .first = 0x0591, .last = 0x05BD },
    .{ .first = 0x0610, .last = 0x061A },
    .{ .first = 0x064B, .last = 0x065F },
    .{ .first = 0x06D6, .last = 0x06DC },
    .{ .first = 0x0730, .last = 0x074A },
    .{ .first = 0x07A6, .last = 0x07B0 },
    .{ .first = 0x0816, .last = 0x0819 },
    .{ .first = 0x08D3, .last = 0x08E1 },
    .{ .first = 0x093A, .last = 0x093C },
    .{ .first = 0x0941, .last = 0x0948 },
    .{ .first = 0x1AB0, .last = 0x1AFF },
    .{ .first = 0x1DC0, .last = 0x1DFF },
    .{ .first = 0x200B, .last = 0x200F },
    .{ .first = 0x202A, .last = 0x202E },
    .{ .first = 0x2060, .last = 0x2064 },
    .{ .first = 0x20D0, .last = 0x20FF },
    .{ .first = 0xFE00, .last = 0xFE0F },
    .{ .first = 0xFE20, .last = 0xFE2F },
    .{ .first = 0xE0100, .last = 0xE01EF },
};

const wide_ranges = [_]CodepointRange{
    .{ .first = 0x1100, .last = 0x115F },
    .{ .first = 0x2329, .last = 0x232A },
    .{ .first = 0x2E80, .last = 0x303E },
    .{ .first = 0x3041, .last = 0x33FF },
    .{ .first = 0x3400, .last = 0x4DBF },
    .{ .first = 0x4E00, .last = 0x9FFF },
    .{ .first = 0xA000, .last = 0xA4CF },
    .{ .first = 0xA960, .last = 0xA97F },
    .{ .first = 0xAC00, .last = 0xD7A3 },
    .{ .first = 0xF900, .last = 0xFAFF },
    .{ .first = 0xFE10, .last = 0xFE19 },
    .{ .first = 0xFE30, .last = 0xFE6F },
    .{ .first = 0xFF00, .last = 0xFF60 },
    .{ .first = 0xFFE0, .last = 0xFFE6 },
    .{ .first = 0x1F000, .last = 0x1FAFF },
    .{ .first = 0x20000, .last = 0x2FFFD },
    .{ .first = 0x30000, .last = 0x3FFFD },
};

fn codepointWidth(codepoint: u21) u8 {
    if (inRanges(&zero_width_ranges, codepoint)) return 0;
    if (inRanges(&wide_ranges, codepoint)) return 2;
    return 1;
}

fn inRanges(ranges: []const CodepointRange, codepoint: u21) bool {
    for (ranges) |range| {
        if (codepoint < range.first) return false;
        if (codepoint <= range.last) return true;
    }
    return false;
}

fn graphemeWidth(grapheme_text: []const u8) u8 {
    var width: u8 = 0;
    var index: usize = 0;
    while (index < grapheme_text.len) {
        const first_byte = grapheme_text[index];
        if (first_byte < 0x80) {
            if (width == 0) width = 1;
            index += 1;
            continue;
        }
        const sequence_len = std.unicode.utf8ByteSequenceLength(first_byte) catch {
            if (width == 0) width = 1;
            index += 1;
            continue;
        };
        const byte_count: usize = sequence_len;
        if (index + byte_count > grapheme_text.len) break;
        const codepoint = std.unicode.utf8Decode(grapheme_text[index..][0..byte_count]) catch {
            if (width == 0) width = 1;
            index += 1;
            continue;
        };
        const cp_width = codepointWidth(codepoint);
        if (cp_width == 2) return 2;
        if (cp_width == 1 and width == 0) width = 1;
        index += byte_count;
    }
    return if (width == 0) 1 else width;
}

fn isControlByte(byte: u8) bool {
    return byte < 0x20 or byte == 0x7f;
}

fn isControlCodepoint(codepoint: u21) bool {
    return codepoint < 0x20 or (codepoint >= 0x7f and codepoint <= 0x9f);
}

const test_options: Options = .{
    .sync_output = false,
    .hide_cursor = false,
};

fn initTestRenderer(allocator: std.mem.Allocator, cols: u16, rows: u16) !Renderer {
    return Renderer.init(allocator, .{ .cols = cols, .rows = rows }, test_options);
}

fn renderFixed(renderer: *Renderer, buffer: []u8) ![]const u8 {
    var writer = std.Io.Writer.fixed(buffer);
    _ = try renderer.render(&writer);
    return writer.buffered();
}

test "cell grapheme handling" {
    const ascii = Cell.init("a");
    try std.testing.expectEqualStrings("a", ascii.grapheme());
    try std.testing.expectEqual(@as(u8, 1), ascii.width);

    const wide = Cell.init("界");
    try std.testing.expectEqualStrings("界", wide.grapheme());
    try std.testing.expectEqual(@as(u8, 2), wide.width);

    const combining = Cell.init("e\xcc\x81");
    try std.testing.expectEqualStrings("e\xcc\x81", combining.grapheme());
    try std.testing.expectEqual(@as(u8, 1), combining.width);

    const control = Cell.init("a\x1b\nb");
    try std.testing.expectEqualStrings("a??b", control.grapheme());
    try std.testing.expectEqual(@as(u8, 1), control.width);

    const invalid = Cell.init(&[_]u8{ 0xff, 'a' });
    try std.testing.expectEqualStrings("?a", invalid.grapheme());

    const empty = Cell.init("");
    try std.testing.expectEqualStrings(" ", empty.grapheme());
    try std.testing.expectEqual(@as(u8, 1), empty.width);
}

test "render full frame then unchanged frame is silent" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 4, 2);
    defer renderer.deinit();
    const grid = renderer.frame();
    grid.setCell(0, 0, Cell.init("a"));
    grid.setCell(1, 0, Cell.init("b"));

    var buffer: [1024]u8 = undefined;
    var writer = std.Io.Writer.fixed(&buffer);
    const first = try renderer.render(&writer);
    try std.testing.expect(first.changed);
    try std.testing.expect(first.full_redraw);
    try std.testing.expectEqual(@as(u32, 2), first.cell_count_changed);
    try std.testing.expectEqual(@as(u32, 1), first.row_count_changed);
    try std.testing.expectEqual(@as(u64, 13), first.byte_count);
    try std.testing.expectEqualStrings("\x1b[0m\x1b[2J\x1b[Hab", writer.buffered());

    var noop_writer = std.Io.Writer.fixed(&buffer);
    const noop = try renderer.render(&noop_writer);
    try std.testing.expect(!noop.changed);
    try std.testing.expectEqual(@as(u64, 0), noop.byte_count);
    try std.testing.expectEqualStrings("", noop_writer.buffered());

    _ = renderer.frame();
    var cleared_writer = std.Io.Writer.fixed(&buffer);
    const cleared = try renderer.render(&cleared_writer);
    try std.testing.expect(cleared.changed);
    try std.testing.expect(!cleared.full_redraw);
    try std.testing.expectEqual(@as(u32, 2), cleared.cell_count_changed);
    try std.testing.expectEqualStrings("\x1b[1;1H  ", cleared_writer.buffered());
}

test "render emits only the changed cell and minimizes cursor moves" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 5, 2);
    defer renderer.deinit();
    const initial = renderer.frame();
    initial.setCell(0, 0, Cell.init("a"));
    initial.setCell(1, 0, Cell.init("b"));

    var buffer: [1024]u8 = undefined;
    _ = try renderFixed(&renderer, &buffer);

    const adjacent = renderer.frame();
    adjacent.setCell(0, 0, Cell.init("a"));
    adjacent.setCell(1, 0, Cell.init("b"));
    adjacent.setCell(2, 0, Cell.init("X"));
    var adjacent_writer = std.Io.Writer.fixed(&buffer);
    const adjacent_stats = try renderer.render(&adjacent_writer);
    try std.testing.expectEqual(@as(u32, 1), adjacent_stats.cell_count_changed);
    try std.testing.expectEqual(@as(u32, 1), adjacent_stats.row_count_changed);
    try std.testing.expectEqualStrings("X", adjacent_writer.buffered());

    const backward = renderer.frame();
    backward.setCell(0, 0, Cell.init("Z"));
    backward.setCell(1, 0, Cell.init("b"));
    backward.setCell(2, 0, Cell.init("X"));
    try std.testing.expectEqualStrings("\x1b[1;1HZ", try renderFixed(&renderer, &buffer));

    const forward = renderer.frame();
    forward.setCell(0, 0, Cell.init("Z"));
    forward.setCell(1, 0, Cell.init("b"));
    forward.setCell(2, 0, Cell.init("X"));
    forward.setCell(4, 0, Cell.init("d"));
    try std.testing.expectEqualStrings("\x1b[3Cd", try renderFixed(&renderer, &buffer));
}

test "render styles only on style transitions" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 3, 1);
    defer renderer.deinit();
    const red_bold: Style = .{ .bold = true, .fg = .{ .index = 1 } };
    const grid = renderer.frame();
    grid.setCell(0, 0, Cell.initStyled("a", red_bold));
    grid.setCell(1, 0, Cell.initStyled("b", .{}));

    var buffer: [1024]u8 = undefined;
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[H\x1b[0;1;31ma\x1b[0mb",
        try renderFixed(&renderer, &buffer),
    );

    const next = renderer.frame();
    next.setCell(0, 0, Cell.initStyled("a", red_bold));
    next.setCell(1, 0, Cell.initStyled("b", .{}));
    next.setCell(2, 0, Cell.initStyled("c", .{
        .italic = true,
        .fg = .{ .rgb = .{ 1, 2, 3 } },
        .bg = .{ .index = 200 },
    }));
    try std.testing.expectEqualStrings(
        "\x1b[0;3;38;2;1;2;3;48;5;200mc",
        try renderFixed(&renderer, &buffer),
    );

    const same_style = renderer.frame();
    same_style.setCell(0, 0, Cell.initStyled("a", red_bold));
    same_style.setCell(1, 0, Cell.initStyled("b", .{}));
    same_style.setCell(2, 0, Cell.initStyled("c", .{
        .italic = true,
        .fg = .{ .rgb = .{ 1, 2, 3 } },
        .bg = .{ .index = 200 },
    }));
    try std.testing.expectEqualStrings("", try renderFixed(&renderer, &buffer));
}

test "render carries style state across frames" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 3, 1);
    defer renderer.deinit();
    const red: Style = .{ .fg = .{ .index = 1 } };
    renderer.frame().setCell(0, 0, Cell.initStyled("a", red));
    var buffer: [512]u8 = undefined;
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[H\x1b[0;31ma",
        try renderFixed(&renderer, &buffer),
    );
    const next = renderer.frame();
    next.setCell(0, 0, Cell.initStyled("a", red));
    next.setCell(1, 0, Cell.initStyled("b", red));
    try std.testing.expectEqualStrings("b", try renderFixed(&renderer, &buffer));
}

test "wide glyphs clear their trailing cell when replaced" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 3, 1);
    defer renderer.deinit();
    renderer.frame().setCell(0, 0, Cell.init("界"));
    var buffer: [512]u8 = undefined;
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[H界",
        try renderFixed(&renderer, &buffer),
    );
    try std.testing.expectEqualStrings("", try renderFixed(&renderer, &buffer));

    const next = renderer.frame();
    next.setCell(0, 0, Cell.init("a"));
    try std.testing.expectEqualStrings("\x1b[1;1Ha ", try renderFixed(&renderer, &buffer));
}

test "covered wide cells are skipped" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 3, 1);
    defer renderer.deinit();
    var wide = Cell.init("x");
    wide.width = 2;
    const grid = renderer.frame();
    grid.setCell(0, 0, wide);
    grid.setCell(1, 0, Cell.init("y"));
    var buffer: [512]u8 = undefined;
    var writer = std.Io.Writer.fixed(&buffer);
    const first = try renderer.render(&writer);
    try std.testing.expectEqual(@as(u32, 1), first.cell_count_changed);
    try std.testing.expectEqualStrings("\x1b[0m\x1b[2J\x1b[Hx", writer.buffered());
    try std.testing.expectEqualStrings("", try renderFixed(&renderer, &buffer));
}

test "wide glyphs clip at the right edge" {
    var cells: [3]Cell = @splat(Cell.blank);
    var grid: Grid = .{ .cols = 3, .rows = 1, .cells = &cells };
    const style: Style = .{ .bg = .{ .index = 2 } };
    grid.setCell(2, 0, Cell.initStyled("界", style));
    const cell = grid.getCell(2, 0).?;
    try std.testing.expectEqualStrings(" ", cell.grapheme());
    try std.testing.expectEqual(@as(u8, 1), cell.width);
    try std.testing.expect(cell.style.eql(style));
}

test "cell graphemes are sanitized in rendered output" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 8, 1);
    defer renderer.deinit();
    renderer.frame().setCell(0, 0, Cell.init("a\x1b[2Jb"));
    var buffer: [512]u8 = undefined;
    const output = try renderFixed(&renderer, &buffer);
    try std.testing.expectEqualStrings("\x1b[0m\x1b[2J\x1b[Ha?[2Jb", output);
}

test "sync output and cursor hiding wrap changed frames only" {
    const allocator = std.testing.allocator;
    var renderer = try Renderer.init(allocator, .{ .cols = 2, .rows = 1 }, .{});
    defer renderer.deinit();
    renderer.frame().setCell(0, 0, Cell.init("x"));
    var buffer: [512]u8 = undefined;
    var writer = std.Io.Writer.fixed(&buffer);
    const first = try renderer.render(&writer);
    try std.testing.expect(first.changed);
    try std.testing.expectEqualStrings(
        "\x1b[?2026h\x1b[?25l\x1b[0m\x1b[2J\x1b[Hx\x1b[?2026l",
        writer.buffered(),
    );

    const next = renderer.frame();
    next.setCell(0, 0, Cell.init("x"));
    next.setCell(1, 0, Cell.init("y"));
    var next_writer = std.Io.Writer.fixed(&buffer);
    _ = try renderer.render(&next_writer);
    try std.testing.expectEqualStrings("\x1b[?2026hy\x1b[?2026l", next_writer.buffered());

    var noop_writer = std.Io.Writer.fixed(&buffer);
    const noop = try renderer.render(&noop_writer);
    try std.testing.expect(!noop.changed);
    try std.testing.expectEqualStrings("", noop_writer.buffered());
}

test "resize and invalidate force full redraws" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 2, 1);
    defer renderer.deinit();
    renderer.frame().setCell(0, 0, Cell.init("a"));
    var buffer: [512]u8 = undefined;
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[Ha",
        try renderFixed(&renderer, &buffer),
    );

    try renderer.resize(.{ .cols = 2, .rows = 1 });
    try std.testing.expectEqualStrings("", try renderFixed(&renderer, &buffer));

    renderer.invalidate();
    renderer.frame().setCell(0, 0, Cell.init("a"));
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[Ha",
        try renderFixed(&renderer, &buffer),
    );

    try renderer.resize(.{ .cols = 3, .rows = 2 });
    renderer.frame().setCell(0, 0, Cell.init("b"));
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[Hb",
        try renderFixed(&renderer, &buffer),
    );
}

test "writer failure invalidates the cached frame" {
    const allocator = std.testing.allocator;
    var renderer = try initTestRenderer(allocator, 2, 1);
    defer renderer.deinit();
    renderer.frame().setCell(0, 0, Cell.init("a"));
    var small: [4]u8 = undefined;
    var small_writer = std.Io.Writer.fixed(&small);
    try std.testing.expectError(error.WriteFailed, renderer.render(&small_writer));

    var large: [128]u8 = undefined;
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[Ha",
        try renderFixed(&renderer, &large),
    );
}

test "grid clipping and filling" {
    var cells: [12]Cell = @splat(Cell.blank);
    var grid: Grid = .{ .cols = 4, .rows = 3, .cells = &cells };
    grid.setCell(4, 0, Cell.init("x"));
    grid.setCell(0, 3, Cell.init("x"));
    try std.testing.expectEqualStrings(" ", grid.getCell(0, 0).?.grapheme());
    try std.testing.expectEqual(@as(?*const Cell, null), grid.getCell(4, 0));

    grid.fillRect(.{ .col = 2, .row = 1, .width = 5, .height = 5 }, Cell.init("z"));
    try std.testing.expectEqualStrings("z", grid.getCell(2, 1).?.grapheme());
    try std.testing.expectEqualStrings("z", grid.getCell(3, 2).?.grapheme());
    try std.testing.expectEqualStrings(" ", grid.getCell(1, 1).?.grapheme());
}

test "drawText wraps newlines and wide glyphs" {
    var cells: [6]Cell = @splat(Cell.blank);
    var grid: Grid = .{ .cols = 3, .rows = 2, .cells = &cells };
    grid.drawText(.{ .col = 0, .row = 0, .width = 3, .height = 2 }, "abcd", .{});
    try std.testing.expectEqualStrings("a", grid.getCell(0, 0).?.grapheme());
    try std.testing.expectEqualStrings("b", grid.getCell(1, 0).?.grapheme());
    try std.testing.expectEqualStrings("c", grid.getCell(2, 0).?.grapheme());
    try std.testing.expectEqualStrings("d", grid.getCell(0, 1).?.grapheme());

    grid.clear();
    grid.drawText(.{ .col = 0, .row = 0, .width = 3, .height = 2 }, "a界x", .{});
    try std.testing.expectEqualStrings("a", grid.getCell(0, 0).?.grapheme());
    try std.testing.expectEqualStrings("界", grid.getCell(1, 0).?.grapheme());
    try std.testing.expectEqual(@as(u8, 2), grid.getCell(1, 0).?.width);
    try std.testing.expectEqualStrings("x", grid.getCell(0, 1).?.grapheme());

    grid.clear();
    grid.drawText(.{ .col = 0, .row = 0, .width = 3, .height = 2 }, "ab\nc", .{});
    try std.testing.expectEqualStrings("a", grid.getCell(0, 0).?.grapheme());
    try std.testing.expectEqualStrings("b", grid.getCell(1, 0).?.grapheme());
    try std.testing.expectEqualStrings("c", grid.getCell(0, 1).?.grapheme());
}

test "drawGrid copies clipped cells" {
    var source_cells: [4]Cell = @splat(Cell.blank);
    source_cells[0] = Cell.init("a");
    source_cells[1] = Cell.init("b");
    source_cells[2] = Cell.init("c");
    source_cells[3] = Cell.init("d");
    var source: Grid = .{ .cols = 2, .rows = 2, .cells = &source_cells };

    var target_cells: [8]Cell = @splat(Cell.blank);
    var target: Grid = .{ .cols = 4, .rows = 2, .cells = &target_cells };
    target.drawGrid(.{ .col = 1, .row = 0, .width = 1, .height = 2 }, &source);
    try std.testing.expectEqualStrings("a", target.getCell(1, 0).?.grapheme());
    try std.testing.expectEqualStrings("c", target.getCell(1, 1).?.grapheme());
    try std.testing.expectEqualStrings(" ", target.getCell(2, 0).?.grapheme());
}

test "layout splits fixed percent and fill" {
    const rect: Rect = .{ .col = 2, .row = 3, .width = 100, .height = 20 };
    var out: [3]Rect = undefined;
    const parts = splitHorizontal(rect, &.{
        Constraint.fixed(10),
        Constraint.percent(50),
        Constraint.fill(1),
    }, &out);
    try std.testing.expectEqual(@as(usize, 3), parts.len);
    try std.testing.expectEqual(Rect{ .col = 2, .row = 3, .width = 10, .height = 20 }, parts[0]);
    try std.testing.expectEqual(Rect{ .col = 12, .row = 3, .width = 50, .height = 20 }, parts[1]);
    try std.testing.expectEqual(Rect{ .col = 62, .row = 3, .width = 40, .height = 20 }, parts[2]);

    var fills: [2]Rect = undefined;
    _ = splitHorizontal(.{ .col = 0, .row = 0, .width = 30, .height = 1 }, &.{
        Constraint.fill(1),
        Constraint.fill(2),
    }, &fills);
    try std.testing.expectEqual(@as(u16, 10), fills[0].width);
    try std.testing.expectEqual(@as(u16, 20), fills[1].width);

    var rows: [2]Rect = undefined;
    _ = splitVertical(.{ .col = 1, .row = 1, .width = 10, .height = 11 }, &.{
        Constraint.fixed(3),
        Constraint.fill(1),
    }, &rows);
    try std.testing.expectEqual(Rect{ .col = 1, .row = 1, .width = 10, .height = 3 }, rows[0]);
    try std.testing.expectEqual(Rect{ .col = 1, .row = 4, .width = 10, .height = 8 }, rows[1]);
}

test "layout bounds and overflow" {
    var out: [2]Rect = undefined;
    _ = splitHorizontal(.{ .col = 0, .row = 0, .width = 20, .height = 1 }, &.{
        Constraint.fill(1).withMin(12),
        Constraint.fill(1).withMax(4),
    }, &out);
    try std.testing.expectEqual(@as(u16, 16), out[0].width);
    try std.testing.expectEqual(@as(u16, 4), out[1].width);

    var tight: [2]Rect = undefined;
    _ = splitHorizontal(.{ .col = 0, .row = 0, .width = 10, .height = 1 }, &.{
        Constraint.fixed(7),
        Constraint.fixed(6),
    }, &tight);
    try std.testing.expectEqual(@as(u16, 7), tight[0].width);
    try std.testing.expectEqual(@as(u16, 3), tight[1].width);
    try std.testing.expectEqual(@as(u16, 10), tight[0].width + tight[1].width);
}

test "size classes" {
    try std.testing.expectEqual(SizeClass.compact, sizeClass(40, .{}));
    try std.testing.expectEqual(SizeClass.medium, sizeClass(80, .{}));
    try std.testing.expectEqual(SizeClass.expanded, sizeClass(120, .{}));
    try std.testing.expectEqual(SizeClass.expanded, sizeClass(80, .{
        .col_count_compact_max = 40,
        .col_count_medium_max = 60,
    }));
}

test "works with static allocator using preallocated capacity" {
    const StaticAllocator = @import("static_allocator.zig");
    var static_allocator = StaticAllocator.init(std.testing.allocator);
    var renderer = try Renderer.init(static_allocator.allocator(), .{ .cols = 4, .rows = 2 }, .{
        .sync_output = false,
        .hide_cursor = false,
        .output_byte_count_max = 4096,
        .grid_size_max = .{ .cols = 8, .rows = 4 },
    });
    static_allocator.transition_from_init_to_static();

    const first = renderer.frame();
    first.setCell(0, 0, Cell.init("a"));
    var buffer: [4096]u8 = undefined;
    var first_writer = std.Io.Writer.fixed(&buffer);
    _ = try renderer.render(&first_writer);
    try std.testing.expectEqualStrings("\x1b[0m\x1b[2J\x1b[Ha", first_writer.buffered());

    try renderer.resize(.{ .cols = 6, .rows = 3 });
    const next = renderer.frame();
    next.setCell(1, 1, Cell.init("b"));
    var resize_writer = std.Io.Writer.fixed(&buffer);
    _ = try renderer.render(&resize_writer);
    try std.testing.expectEqualStrings(
        "\x1b[0m\x1b[2J\x1b[H\x1b[2;2Hb",
        resize_writer.buffered(),
    );

    try std.testing.expectError(
        error.SizeExceedsCapacity,
        renderer.resize(.{ .cols = 9, .rows = 4 }),
    );
    try std.testing.expectError(
        error.SizeExceedsCapacity,
        renderer.resize(.{ .cols = 8, .rows = 5 }),
    );

    static_allocator.transition_from_static_to_deinit();
    renderer.deinit();
}

test "fixed output capacity returns an error instead of allocating" {
    const StaticAllocator = @import("static_allocator.zig");
    var static_allocator = StaticAllocator.init(std.testing.allocator);
    var renderer = try Renderer.init(static_allocator.allocator(), .{ .cols = 2, .rows = 1 }, .{
        .sync_output = false,
        .hide_cursor = false,
        .output_byte_count_max = 4,
        .grid_size_max = .{ .cols = 2, .rows = 1 },
    });
    static_allocator.transition_from_init_to_static();

    renderer.frame().setCell(0, 0, Cell.init("a"));
    var buffer: [32]u8 = undefined;
    var writer = std.Io.Writer.fixed(&buffer);
    try std.testing.expectError(error.WriteFailed, renderer.render(&writer));
    try std.testing.expectEqualStrings("", writer.buffered());

    static_allocator.transition_from_static_to_deinit();
    renderer.deinit();
}

test "init rejects initial size larger than grid capacity" {
    try std.testing.expectError(
        error.SizeExceedsCapacity,
        Renderer.init(std.testing.allocator, .{ .cols = 5, .rows = 2 }, .{
            .grid_size_max = .{ .cols = 4, .rows = 4 },
        }),
    );
}
