require("utils")
local GameObject = require("GameObject")

local SpaceMedusa = {}
-- LÖVE 11.5 uses LuaJIT 2.1 (Lua 5.1), which needs atan2; math.atan(y, x) needs Lua 5.3+.
local atan2 = (_VERSION == "Lua 5.1" or _VERSION == "Lua 5.2") and math.atan2 or math.atan

SpaceMedusa.new = function()
    local self = GameObject.new()
    local SpaceMedusaPng = Assets.images.spaceMedusa
    local widthImage = SpaceMedusaPng:getWidth()
    local heightImage = SpaceMedusaPng:getHeight()

    self.nameInstance = "SPACE_MEDUSA"
    self.imageRatio = 0.55
    self.imageRadius = (widthImage / 2) * self.imageRatio
    self.position.x = SCREEN_WIDTH * love.math.random()
    self.position.y = SCREEN_HIGH * love.math.random()

    local MAX_SPEED = 300 * love.math.random()
    self.velocity.x = MAX_SPEED * randomSign() * love.math.random()
    self.velocity.y = MAX_SPEED * randomSign() * love.math.random()

    local function updateOrientation()
        if self.velocity.x ~= 0 or self.velocity.y ~= 0 then
            self.angle = atan2(self.velocity.y, self.velocity.x) + (0.5 * math.pi)
        end
    end

    updateOrientation()

    function self.draw()
        love.graphics.draw(SpaceMedusaPng, self.position.x, self.position.y, self.angle, self.imageRatio,
            self.imageRatio, widthImage / 2, heightImage / 2)
    end

    function self.update(dt)
        self.move(dt)
        updateOrientation()
    end

    return self
end

return SpaceMedusa
