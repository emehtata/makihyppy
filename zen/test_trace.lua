local Game = dofile("zen/game.lua")
local scenario = arg[1]
local game = Game.new()
game:start_practice()
game:action("jump")

for frame = 1, 500 do
    if scenario ~= "missed" and game.phase == "approach" and game.x == 65 then
        game:action("jump")
    end
    local held
    if game.phase == "flight" then
        if scenario == "flightfall" then held = "right"
        elseif scenario == "clean" or scenario == "touchdownfall" then
            if game.stance < 3 then held = "right"
            elseif scenario == "clean" and game.x >= 115 and game.stance > 2 then held = "left" end
        end
    elseif game.phase == "runout" then
        if game.runout_x < 205 then held = "right"
        elseif game.runout_x < 215 then held = "left"
        else held = "jump" end
    end
    game:step(held)
    if game.phase == "result" then
        print("result")
        return
    end
    print(string.format("%s,%d,%d,%.5f,%d,%d,%d,%.5f,%d,%d,%d,%d,%d",
        game.phase, game.x, game.skier_x, game.skier_y, game.sprite, game.stance,
        game.h, game.k, game.l0, game.l1, game.l4, game.lm, game.penalty))
end
error("scenario did not finish")
