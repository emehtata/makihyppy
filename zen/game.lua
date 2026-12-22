-- Adapted from the MIT-licensed browser port, Copyright (c) 2026 Esa Mehtätalo.
local Game = {}
Game.__index = Game

local data = {
    91,91,91,91,91,92,92,93,93,94,94,95,95,96,97,98,98,99,100,101,102,103,104,105,106,107,108,
    81,81,81,81,81,82,82,82,83,83,84,84,84,85,85,85,86,87,88,89,90,90,91,92,93
}
local hill, flight = {}, {}
for x = 0, 20 do hill[x] = 18 end
for x = 21, 70 do hill[x] = 80 - math.floor(0.0248 * (x - 70)^2) end
for x = 71, 83 do hill[x] = 90 end
for x = 84, 110 do hill[x] = data[x - 83] end
for x = 111, 200 do hill[x] = 180 - math.floor(0.008765432099 * (x - 200)^2) end
flight[0] = 0
for x = 1, 25 do flight[x] = 63 end
for x = 26, 50 do flight[x] = data[x + 2] - 16 end
for x = 51, 99 do flight[x] = 1.68182 * (x - 51) + 78 end
flight[100] = 0
Game.hill = hill

local function clamp(v, low, high)
    return math.max(low, math.min(high, v))
end

function Game.new()
    return setmetatable({
        phase = "menu", best = 0, opponents = 3, rounds = 2,
        results = nil, mode = nil
    }, Game)
end

function Game:reset_jump()
    self.phase, self.x, self.h, self.k, self.stance = "ready", 4, 0, 0, 0
    self.triggered, self.st, self.penalty = false, 1, 0
    self.elapsed = 0
    self.l0, self.l1, self.l4, self.lm = 1, 0, 0, 0
    self.prev, self.last = 0, 0
    self.skier_x, self.skier_y = 4, hill[4] - 17
    self.sprite = 10
end

function Game:start_practice()
    self.mode, self.competition, self.result = "practice", nil, nil
    self:reset_jump()
end

function Game:start_competition()
    self.mode, self.result = "competition", nil
    local competitors = {{name = "YOU", total = 0, human = true}}
    for i = 1, self.opponents do
        competitors[#competitors + 1] = {
            name = "AI " .. i, total = 0, skill = 0.35 + math.random() * 0.65
        }
    end
    self.competition = {round = 1, competitors = competitors}
    self:reset_jump()
end

function Game:mark(mark)
    if mark ~= 0 then
        self.l0 = self.l0 + 1
        if mark == 1 then self.l1 = self.l1 + 1
        elseif mark == 4 then self.l4 = self.l4 + 1
        elseif mark ~= self.prev then self.lm = self.lm + 1 end
        self.last = mark
    end
    self.prev = mark
end

function Game:action(action)
    if self.phase == "menu" then
        if action == "left" then self:start_practice()
        elseif action == "right" then self.phase = "setup" end
    elseif self.phase == "setup" then
        if action == "left" then self.opponents = self.opponents % 8 + 1
        elseif action == "right" then self.rounds = self.rounds % 6 + 1
        elseif action == "jump" then self:start_competition() end
    elseif self.phase == "standings" then
        if action == "jump" then
            if self.competition.round >= self.rounds then self.phase = "menu"
            else
                self.competition.round = self.competition.round + 1
                self:reset_jump()
            end
        end
    elseif self.phase == "result" then
        if action == "jump" then
            if self.mode == "competition" then self:complete_round()
            else self:reset_jump() end
        end
    elseif self.phase == "ready" and action == "jump" then
        self.phase = "approach"
    elseif self.phase == "approach" and action == "jump" and not self.triggered and self.x > 59 then
        self.triggered, self.h, self.stance = true, self.x, 2
        self.st = self.h > 62 and self.h < 68 and 2 or 1
        if self.st == 1 then self.k = self.k + 2 end
        self.k = self.k + math.abs(65 - self.h)
    end
end

function Game:finish()
    local l0 = math.max(0, self.l0 - (self.penalty ~= 0 and 15 or 0))
    local idx = clamp(70 + l0, 0, 200)
    local distance = math.floor(1.9 * math.sqrt(l0^2 + (hill[idx] - 80)^2)) / 2
    local p1 = math.max(0, 4 - math.abs(65 - self.h) * 0.5)
    local p2 = math.max(0, 12 - 10 * (self.l1 + self.l4) / math.max(1, self.l0) - 0.3 * self.lm)
    local p3 = self.last == 1 and 4 or self.last == 2 and 3 or self.last ~= 0 and 2 or 0
    local base = math.floor(math.max(2.5, p1 + p2 + p3 - self.penalty) * 2) / 2
    local bonus = distance < 60 and 0 or math.floor((distance - 60) * 600 / 55) / 10
    local spread = math.random(0, 2) * 0.5
    local marks = {base + spread, base - spread}
    marks[3] = base + spread - math.floor(math.random() * spread * 4) * 0.5
    marks[4] = base + spread - math.floor(math.random() * spread * 4) * 0.5
    marks[5] = 5 * base - marks[1] - marks[2] - marks[3] - marks[4]
    local sum, low, high = 0, 20, 0
    for i = 1, 5 do
        marks[i] = clamp(marks[i], 0, 20)
        sum, low, high = sum + marks[i], math.min(low, marks[i]), math.max(high, marks[i])
    end
    self.result = {distance = distance, marks = marks, points = sum - low - high + bonus, fall = self.penalty ~= 0}
    self.best = math.max(self.best, distance)
    self.phase = "result"
end

function Game:complete_round()
    local comp = self.competition
    comp.competitors[1].total = comp.competitors[1].total + self.result.points
    for i = 2, #comp.competitors do
        local ai = comp.competitors[i]
        local fall = math.random() > 0.85 + ai.skill * 0.13
        local distance = clamp(60 + ai.skill * 55 + (math.random() - 0.5) * 24 - (fall and 20 or 0), 45, 126)
        local bonus = distance < 60 and 0 or math.floor((distance - 60) * 600 / 55) / 10
        local style = clamp(5 + ai.skill * 11 + (math.random() - 0.5) * 6 - (fall and 10 or 0), 0, 20)
        ai.total = ai.total + math.floor((style * 3 + bonus) * 10 + 0.5) / 10
    end
    self.phase = "standings"
end

function Game:step(held)
    if self.phase == "approach" then
        self.x = self.x + 1
        self.skier_x, self.skier_y, self.sprite = self.x, hill[self.x] - 17, self.triggered and 2 or 0
        if self.x >= 70 then
            self.stance = self.st
            if self.h < 60 then self.k, self.h = self.k + 35, 50 end
            self.x, self.elapsed, self.phase = 71, 0, "flight"
        end
    elseif self.phase == "flight" then
        if (held == "left" or held == "right") and self.elapsed >= 4 then
            self.stance = self.stance + (held == "left" and -1 or 1)
            self.k, self.elapsed = self.k + 0.3, 0
        else self.elapsed = self.elapsed + 1 end
        if self.stance == 1 or self.stance == 4 then self.k = self.k + 0.5
        elseif self.stance ~= 3 then self.k = self.k + 0.3 end
        local idx = clamp(math.floor(self.x + self.k - 70 + 0.5), 0, 100)
        if self.stance < 1 or self.stance > 4 then
            self.penalty, self.phase, self.crash_x = 10, "crash", self.x
        elseif flight[idx] + 16 >= hill[self.x] then
            if self.stance <= 2 then
                self.phase, self.landing_x = "landing", self.x
            else self.penalty, self.phase, self.crash_x = 10, "crash", self.x end
        else
            self:mark(self.stance)
            self.skier_x, self.skier_y, self.sprite = self.x, flight[idx], self.stance
            self.x = self.x + 1
            if self.x > 180 then
                if self.stance <= 2 then self.phase, self.landing_x = "landing", self.x
                else self.penalty, self.phase, self.crash_x = 10, "crash", self.x end
            end
        end
    elseif self.phase == "crash" then
        self.k = self.k + 0.5
        local idx = clamp(math.floor(self.crash_x + self.k - 70 + 0.5), 0, 100)
        if self.crash_x >= 170 or flight[idx] + 16 >= hill[self.crash_x] then
            self.phase, self.crash_land_x, self.crash_offset = "crash_land", self.crash_x, 0
        else
            self:mark(5)
            self.skier_x, self.skier_y, self.sprite = self.crash_x, flight[idx], 5
            self.crash_x = self.crash_x + 1
        end
    elseif self.phase == "landing" then
        if self.landing_x <= self.x + 5 then
            self.skier_x, self.skier_y, self.sprite = self.landing_x, hill[self.landing_x] - 14, 1
            self.landing_x = self.landing_x + 1
        elseif self.landing_x <= 195 then
            self.skier_x = self.landing_x
            self.sprite = self.landing_x < 165 and 8 or 12
            self.skier_y = hill[self.landing_x] - (self.landing_x < 165 and 9 or 11)
            self.landing_x = self.landing_x + 1
        else
            self.phase, self.runout_x, self.stance = "runout", 196, 9
        end
    elseif self.phase == "runout" then
        if held == "left" then self.stance = self.stance - 1
        elseif held == "right" then self.stance = self.stance + 1 end
        self.stance = clamp(self.stance, 9, 11)
        self.skier_x = self.runout_x
        self.skier_y = (hill[self.runout_x] or 180) - 17 - (held == "jump" and 3 or 0)
        self.sprite = self.stance
        self.runout_x = self.runout_x + 1
        if self.runout_x > 230 then self:finish() end
    elseif self.phase == "crash_land" then
        if self.crash_land_x <= 200 then
            self.skier_x = self.crash_land_x
            self.skier_y = hill[self.crash_land_x] - 11 + self.crash_offset
            self.sprite = 6
            if self.crash_land_x == 150 then self.crash_offset = -1
            elseif self.crash_land_x == 170 then self.crash_offset = -3
            elseif self.crash_land_x == 183 then self.crash_offset = -6 end
            self.crash_land_x = self.crash_land_x + 1
        elseif self.crash_land_x == 201 then
            self.skier_x, self.skier_y, self.sprite = 201, 163, 7
            self.crash_land_x = 202
        else self:finish() end
    end
end

return Game
