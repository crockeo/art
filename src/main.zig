const std = @import("std");
const Io = std.Io;

const rl = @import("raylib");

pub fn main(init: std.process.Init) !void {
    rl.initWindow(640, 480, "kunst");
    defer rl.closeWindow();

    var prng = blk: {
        var seed: u64 = undefined;
        init.io.random(std.mem.asBytes(&seed));
        break :blk std.Random.DefaultPrng.init(seed);
    };

    var rectangles = std.ArrayList(Rect).empty;
    defer rectangles.deinit(init.gpa);

    while (!rl.windowShouldClose()) {
        {
            var key_pressed: usize = 0;
            while (rl.getKeyPressed() == .g) key_pressed += 1;
            if (key_pressed > 0) {
                try generateScene(init.gpa, &prng, &rectangles, 640, 480);
            }
        }

        rl.beginDrawing();
        defer rl.endDrawing();
        rl.clearBackground(.white);
        for (0..rectangles.items.len) |i| {
            const rect = rectangles.items[rectangles.items.len - i - 1];
            rect.borderRect().draw();
            rect.draw();
        }
    }
}

fn generateScene(
    gpa: std.mem.Allocator,
    prng: *std.Random.DefaultPrng,
    rectangles: *std.ArrayList(Rect),
    screenWidth: i32,
    screenHeight: i32,
) !void {
    rectangles.clearRetainingCapacity();

    const initSize = mulTrunc(@min(screenWidth, screenHeight), randRange(prng, 0.25, 0.5));
    try rectangles.append(gpa, .{
        .color = PietColor.random(prng).raylibColor(),
        .x = @divTrunc(screenWidth, 2),
        .y = @divTrunc(screenHeight, 2),
        .width = initSize,
        .height = initSize,
    });

    var i: usize = 0;
    while (i < rectangles.items.len) : (i += 1) {
        const rect = rectangles.items[i];
        inline for (
            &.{ SideH.left, SideH.left, SideH.right, SideH.right },
            &.{ SideV.top, SideV.bottom, SideV.top, SideV.bottom },
        ) |side_h, side_v| {
            const pos = rect.corner(side_h, side_v);
            const newRect = generateRectangle(prng, pos, rect.width, rect.height);
            if (newRect.width < 4 or newRect.height < 4) break;
            try rectangles.append(gpa, newRect);
        }
    }
}

fn generateRectangle(
    prng: *std.Random.DefaultPrng,
    pos: Vec2,
    parentWidth: i32,
    parentHeight: i32,
) Rect {
    const averageSize = blk: {
        const sumSize = parentWidth + parentHeight;
        const sumSizeF: f32 = @floatFromInt(sumSize);
        break :blk sumSizeF / 2.0;
    };
    const width: i32 = @trunc(averageSize * randRange(prng, 0.2, 0.75));
    const height: i32 = @trunc(averageSize * randRange(prng, 0.2, 0.75));
    return .fromPos(
        PietColor.random(prng).raylibColor(),
        pos,
        width,
        height,
    );
}

fn randRange(prng: *std.Random.DefaultPrng, low: f32, high: f32) f32 {
    return prng.random().float(f32) * (high - low) + low;
}

fn mulTrunc(lhs: i32, rhs: f32) i32 {
    const lhsF: f32 = @floatFromInt(lhs);
    return @trunc(lhsF * rhs);
}

const Rect = struct {
    color: rl.Color,
    x: i32,
    y: i32,
    width: i32,
    height: i32,

    fn fromPos(color: rl.Color, pos: Vec2, width: i32, height: i32) Rect {
        return .{
            .color = color,
            .x = pos.x,
            .y = pos.y,
            .width = width,
            .height = height,
        };
    }

    fn borderRect(self: Rect) Rect {
        return .{
            .color = .black,
            .x = self.x,
            .y = self.y,
            .width = self.width + 2,
            .height = self.height + 2,
        };
    }

    fn draw(self: Rect) void {
        const adjustedX = self.x - @divTrunc(self.width, 2);
        const adjustedY = self.y - @divTrunc(self.height, 2);
        rl.drawRectangle(adjustedX, adjustedY, self.width, self.height, self.color);
    }

    fn corner(self: Rect, side_h: SideH, side_v: SideV) Vec2 {
        return .{
            .x = self.x + side_h.sign() * @divTrunc(self.width, 2),
            .y = self.y + side_v.sign() * @divTrunc(self.height, 2),
        };
    }
};

const Vec2 = struct {
    x: i32,
    y: i32,
};

const SideH = enum {
    left,
    right,

    fn sign(side_h: SideH) i32 {
        return switch (side_h) {
            .left => -1,
            .right => 1,
        };
    }
};

const SideV = enum {
    top,
    bottom,

    fn sign(side_v: SideV) i32 {
        return switch (side_v) {
            .top => -1,
            .bottom => 1,
        };
    }
};

const PietColor = enum(u8) {
    blue,
    red,
    yellow,

    fn random(prng: *std.Random.DefaultPrng) PietColor {
        const maxValue: u8 = @intCast(@typeInfo(PietColor).@"enum".field_values.len - 1);
        return @fromBackingInt(prng.random().intRangeAtMost(u8, 0, maxValue));
    }

    fn raylibColor(self: PietColor) rl.Color {
        return switch (self) {
            .blue => .{ .r = 34, .g = 80, .b = 149, .a = 255 },
            .red => .{ .r = 221, .g = 1, .b = 0, .a = 255 },
            .yellow => .{ .r = 250, .g = 201, .b = 1, .a = 255 },
        };
    }
};
