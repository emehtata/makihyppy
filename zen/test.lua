local Game = dofile("zen/game.lua")
math.randomseed(1)

local game = Game.new()
game:action("left")
assert(game.phase == "ready" and game.mode == "practice")
game:action("jump")
for i = 1, 61 do game:step() end
assert(game.phase == "approach" and game.x == 65)
game:action("jump")
assert(game.h == 65 and game.st == 2 and game.k == 0)
while game.phase == "approach" do game:step() end
assert(game.phase == "flight" and game.stance == 2)
for i = 1, 5 do game:step("right") end
assert(game.stance == 3)
local steps = 0
local seen = {}
while game.phase ~= "result" and steps < 500 do
    local held = game.phase == "flight" and game.x >= 110 and game.stance > 2 and "left" or nil
    game:step(held)
    seen[game.sprite] = true
    if game.phase == "runout" then
        assert(game.runout_x <= 231)
    end
    steps = steps + 1
end
assert(game.phase == "result" and game.result.distance > 0)
assert(seen[1] and seen[8] and seen[12] and seen[9], "clean landing and runout sprites")
assert(game.skier_x == 230, "clean runout must reach x=230")
assert(#game.result.marks == 5 and game.result.points >= 0)
assert(game.best == game.result.distance)
game:action("jump")
assert(game.phase == "ready")

local missed = Game.new()
missed:start_practice()
missed:action("jump")
for i = 1, 66 do missed:step() end
assert(missed.phase == "flight" and missed.h == 50 and missed.k == 35)
steps = 0
while missed.phase ~= "result" and steps < 500 do
    missed:step()
    steps = steps + 1
end
assert(missed.phase == "result")

local crash = Game.new()
crash:start_practice()
crash:action("jump")
for i = 1, 61 do crash:step() end
crash:action("jump")
while crash.phase == "approach" do crash:step() end
local crash_sprites = {}
steps = 0
while crash.phase ~= "result" and steps < 500 do
    crash:step(crash.phase == "flight" and "right" or nil)
    crash_sprites[crash.sprite] = true
    steps = steps + 1
end
assert(crash.phase == "result" and crash.result.fall)
assert(crash_sprites[5] and crash_sprites[6] and crash_sprites[7], "fall animation sprites")
assert(crash.skier_x == 201)

local released = Game.new()
released:start_practice()
released:action("jump")
for i = 1, 61 do released:step() end
released:action("jump")
while released.phase == "approach" do released:step() end
released:step("right")
for i = 1, 5 do released:step() end
assert(released.stance == 2, "released stance input must not be buffered")

local competition = Game.new()
competition:action("right")
assert(competition.phase == "setup")
competition:action("left")
competition:action("right")
competition:action("jump")
assert(competition.mode == "competition" and #competition.competition.competitors == 5)
competition.result = {points = 123}
competition.phase = "result"
competition:action("jump")
assert(competition.phase == "standings" and competition.competition.competitors[1].total == 123)
competition:action("jump")
assert(competition.phase == "ready" and competition.competition.round == 2)
print("Game mechanics and competition tests passed")
