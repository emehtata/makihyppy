local Game = dofile("game.lua")
local sprite_data = dofile("sprites.lua")

screen.orientation(0)
local width, height = screen.width(), screen.height()
local white = color.new(255, 255, 255)
local black = color.new(10, 20, 32)
local blue = color.new(34, 102, 150)
local cyan = color.new(101, 219, 239)
local pale = color.new(200, 226, 238)
local dark = color.new(25, 55, 80)
local game = Game.new()
math.randomseed(os.time())

local function rect(x1, y1, x2, y2, c)
    x1, y1, x2, y2 = math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2)
    screen.fillrect(x1, y1, x2 - x1 + 1, y2 - y1 + 1, c)
end

local function line(x1, y1, x2, y2, c)
    screen.drawline(math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2), c)
end

local function label(x1, y, x2, value, size, c)
    text.size(size)
    text.color(c)
    text.draw(math.floor(x1), math.floor(y), value, "center", math.floor(x2))
end

local function buttons(left, middle, right)
    local top = height - 32
    rect(0, top, width - 1, height - 1, dark)
    line(width / 3, top, width / 3, height - 1, white)
    line(2 * width / 3, top, 2 * width / 3, height - 1, white)
    label(0, top + 8, width / 3, left, 14, white)
    label(width / 3, top + 8, 2 * width / 3, middle, 14, white)
    label(2 * width / 3, top + 8, width - 1, right, 14, white)
end

local scale = math.min((width - 1) / 255, (height - 44) / 192)
local origin_x = (width - 256 * scale) / 2
local origin_y = 12
local function hill_x(x)
    return origin_x + x * scale
end

local function hill_y(y)
    return origin_y + y * scale
end

local sprite_cache = {}
local angles = {-28, -12, 10, 28}
local function sprite_runs(index, angle)
    local key = index * 100 + angle
    if sprite_cache[key] then return sprite_cache[key] end
    local bytes = sprite_data[index + 1]
    local radians = angle * math.pi / 180
    local cosine, sine = math.cos(radians), math.sin(radians)
    local runs = {}
    local low, high = angle == 0 and 0 or -4, angle == 0 and 15 or 19
    for y = low, high do
        local start
        for x = low, high + 1 do
            local sx = math.floor((x + 0.5 - 8) * cosine + (y + 0.5 - 8) * sine + 8)
            local sy = math.floor(-(x + 0.5 - 8) * sine + (y + 0.5 - 8) * cosine + 8)
            local on = false
            if x <= high and sx >= 0 and sx < 16 and sy >= 0 and sy < 16 then
                local byte = bytes[sy + 1 + (sx >= 8 and 16 or 0)]
                on = math.floor(byte / 2^(7 - sx % 8)) % 2 == 1
            end
            if on and not start then start = x
            elseif not on and start then
                runs[#runs + 1] = {start, x, y}
                start = nil
            end
        end
    end
    sprite_cache[key] = runs
    return runs
end

local function skier()
    local angle = game.phase == "flight" and angles[game.stance] or 0
    for _, run in ipairs(sprite_runs(game.sprite, angle or 0)) do
        local x1 = math.floor(hill_x(game.skier_x + run[1]))
        local x2 = math.floor(hill_x(game.skier_x + run[2])) - 1
        local y1 = math.floor(hill_y(game.skier_y + run[3]))
        local y2 = math.floor(hill_y(game.skier_y + run[3] + 1)) - 1
        if x2 >= x1 and y2 >= y1 then rect(x1, y1, x2, y2, blue) end
    end
end

local function terrain(left, right)
    local start = math.max(0, math.floor((left - origin_x) / scale / 2) * 2 - 2)
    local finish = math.min(198, math.ceil((right - origin_x) / scale / 2) * 2)
    if left <= hill_x(70) then
        line(math.max(left, hill_x(0)), hill_y(90), math.min(right, hill_x(70)), hill_y(90), cyan)
    end
    for x = math.max(70, start), finish, 2 do
        line(hill_x(x), hill_y(Game.hill[x]), hill_x(x + 2), hill_y(Game.hill[x + 2]), cyan)
    end
    if right >= hill_x(200) then
        line(hill_x(200), hill_y(180), hill_x(255), hill_y(180), cyan)
    end
    for _, pillar in ipairs({{0, 18, 5}, {17, 18, 20}, {35, 55, 38}, {60, 80, 70}}) do
        local x1, x2 = hill_x(pillar[1]), hill_x(pillar[3])
        if x1 <= right and x2 >= left then
            rect(math.max(x1, left), hill_y(pillar[2]), math.min(x2, right), hill_y(90), black)
        end
    end
    for x = start, math.min(68, finish), 2 do
        line(hill_x(x), hill_y(Game.hill[x]), hill_x(x + 2), hill_y(Game.hill[x + 2]), black)
    end
end

local function draw_hint()
    local hint = "PRESS JUMP TO START"
    if game.phase == "approach" then
        hint = game.x < 60 and "GET READY..." or game.x <= 67 and "JUMP NOW!" or "TOO LATE"
    elseif game.phase == "flight" then
        hint = "STANCE " .. game.stance .. "  |  LAND IN 1 OR 2"
    elseif game.phase == "crash" or game.phase == "crash_land" then
        hint = "FALL!"
    elseif game.phase == "landing" or game.phase == "runout" then hint = "LANDED!" end
    rect(0, 0, width - 1, 11, white)
    label(0, 0, width - 1, hint, 10, dark)
end

local function draw_game()
    rect(0, 0, width - 1, height - 1, white)
    terrain(0, width - 1)
    skier()
    draw_hint()
    buttons("RAISE", "JUMP", "LOWER")
end

local function update_game(old_x, old_y)
    local left, right = math.max(0, hill_x(old_x - 5)), math.min(width - 1, hill_x(old_x + 22))
    rect(left, math.max(0, hill_y(old_y - 5)), right, math.min(height - 33, hill_y(old_y + 22)), white)
    terrain(left, right)
    skier()
    draw_hint()
    screen.update()
end

local function display_phase()
    if game.phase == "menu" or game.phase == "setup" or game.phase == "result"
        or game.phase == "standings" then return game.phase end
    return "game"
end

local function render()
    if game.phase == "menu" then
        rect(0, 0, width - 1, height - 1, pale)
        label(0, 35, width - 1, "MAKIHYPPY", 24, dark)
        label(0, 75, width - 1, "Ski jumping on ZEN", 14, dark)
        label(0, 108, width - 1, "Home button exits", 14, dark)
        buttons("PRACTICE", "", "COMPETE")
    elseif game.phase == "setup" then
        rect(0, 0, width - 1, height - 1, pale)
        label(0, 30, width - 1, "COMPETITION", 20, dark)
        label(0, 70, width - 1, "Opponents: " .. game.opponents, 16, dark)
        label(0, 100, width - 1, "Rounds: " .. game.rounds, 16, dark)
        label(0, 132, width - 1, "You vs computer", 14, dark)
        buttons("OPPONENTS +", "START", "ROUNDS +")
    elseif game.phase == "result" then
        rect(0, 0, width - 1, height - 1, pale)
        label(0, 15, width - 1, game.result.fall and "FALL!" or "LANDED!", 20, dark)
        label(0, 47, width - 1, string.format("%.1f m   %.1f pts", game.result.distance, game.result.points), 18, dark)
        local m = game.result.marks
        label(0, 80, width - 1, string.format("%.1f  %.1f  %.1f  %.1f  %.1f", m[1], m[2], m[3], m[4], m[5]), 14, dark)
        label(0, 110, width - 1, string.format("Best: %.1f m", game.best), 14, dark)
        buttons("", "CONTINUE", "")
    elseif game.phase == "standings" then
        rect(0, 0, width - 1, height - 1, pale)
        label(0, 4, width - 1, "ROUND " .. game.competition.round .. " RESULTS", 16, dark)
        local standings = {}
        for i, player in ipairs(game.competition.competitors) do standings[i] = player end
        table.sort(standings, function(a, b) return a.total > b.total end)
        for i, player in ipairs(standings) do
            label(0, 23 + (i - 1) * 17, width - 1,
                string.format("%d. %s  %.1f", i, player.name, player.total), 13, dark)
        end
        buttons("", game.competition.round == game.rounds and "MENU" or "NEXT ROUND", "")
    else
        draw_game()
    end
    screen.update()
end

render()
local held, touch_active = nil, false
while true do
    local old_display, old_x, old_y = display_phase(), game.skier_x, game.skier_y
    local changed = false
    if control.read() == 1 then
        if control.isTouch() == 1 then
            local event = touch.event()
            local x, y = touch.pos()
            if event == 2 or (event == 4 and not touch_active) then
                touch_active, held = event == 2, nil
                if y >= height - 32 then
                    held = x < width / 3 and "left" or x < 2 * width / 3 and "jump" or "right"
                    game:action(held)
                    changed = true
                end
                if event == 4 then held = nil end
            elseif event == 1 then
                held = nil
            elseif event == 4 or event == 32 then
                held, touch_active = nil, false
            end
        elseif control.isButton() == 1 and button.home() == 1 and button.event() == 1 then
            break
        end
    end
    if game.phase == "approach" or game.phase == "flight" or game.phase == "crash"
        or game.phase == "landing" or game.phase == "runout" or game.phase == "crash_land" then
        game:step(held)
        changed = true
    end
    if changed then
        if old_display == "game" and display_phase() == "game" then update_game(old_x, old_y)
        else render() end
    end
    os.sleep(1)
end
