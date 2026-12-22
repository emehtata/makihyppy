local tick, updates, result_seen, lines, fast_frames = 0, 0, false, 0, 0
local sprite_positions, sprite_frames = {}, {}
local pixels = {}
local game_instance
local events = {
    [0] = 2, [1] = 1, [2] = 4,
    [3] = 2, [4] = 1, [5] = 4,
    [63] = 2, [64] = 1, [65] = 4,
    [100] = 2, [106] = 1, [107] = 4,
    [120] = 2, [125] = 1, [126] = 4,
}
local original_dofile = dofile
dofile = function(path)
    if path == "game.lua" then
        local Game = original_dofile(arg[2])
        local new = Game.new
        Game.new = function(...)
            game_instance = new(...)
            return game_instance
        end
        return Game
    elseif path == "sprites.lua" then
        return original_dofile(arg[3])
    end
    return original_dofile(path)
end
screen = {
    orientation = function(value) assert(value == 0) end,
    width = function() return 400 end,
    height = function() return 240 end,
    fillrect = function(x, y, width, height, ink)
        assert(x >= 0 and y >= 0 and width > 0 and height > 0)
        if ink[1] == 34 and ink[2] == 102 and ink[3] == 150 then
            assert(width <= 20 and height <= 2, "sprite runs must stay small")
            sprite_positions[game_instance.skier_x] = true
            pixels[#pixels + 1] = {x, y, width, height}
        end
    end,
    drawline = function(x1, y1, x2, y2, ink)
        lines = lines + 1
    end,
    update = function()
        updates = updates + 1
        if game_instance and game_instance.phase == "flight" and #pixels > 0 then
            local minx, miny = math.huge, math.huge
            for _, p in ipairs(pixels) do minx, miny = math.min(minx, p[1]), math.min(miny, p[2]) end
            local parts = {}
            for _, p in ipairs(pixels) do
                parts[#parts + 1] = table.concat({p[1] - minx, p[2] - miny, p[3], p[4]}, ",")
            end
            sprite_frames[game_instance.stance] = table.concat(parts, ";")
        end
        pixels = {}
        if lines > 0 and lines <= 30 then fast_frames = fast_frames + 1 end
        lines = 0
    end,
}
color = {new = function(r, g, b) return {r, g, b} end}
text = {
    size = function() end,
    color = function() end,
    draw = function(_, _, value)
        if value == "LANDED!" or value == "FALL!" then result_seen = true end
    end
}
control = {
    read = function()
        if events[tick] or tick == 450 then return 1 end
        return 0
    end,
    isTouch = function() return tick == 450 and 0 or 1 end,
    isButton = function() return 1 end,
}
touch = {
    event = function() return events[tick] end,
    pos = function()
        if tick <= 2 or (tick >= 120 and tick <= 126) then return 20, 220 end
        if tick >= 100 and tick <= 107 then return 350, 220 end
        return 200, 220
    end,
}
button = {home = function() return 1 end, event = function() return 1 end}
os.sleep = function()
    if tick == 63 then assert(game_instance.h == 64, "takeoff must register on press") end
    tick = tick + 1
    assert(tick <= 451, "game failed to exit")
end

assert(loadfile(arg[1]))()
assert(updates > 50 and result_seen)
local distinct_positions = 0
for _ in pairs(sprite_positions) do distinct_positions = distinct_positions + 1 end
assert(distinct_positions > 10, "jumper must be drawn at multiple positions")
assert(fast_frames > 50, "animation should not redraw the entire hill every frame")
assert(sprite_frames[2] and sprite_frames[3] and sprite_frames[2] ~= sprite_frames[3],
    "different flight stances must render different sprites")
print("Compiled app touch, drawing and exit test passed")
