-- Helper for bounce
local Vector2 = require("Vector2")
-- Explicit module imports (avoid globals)
local Asteroid = require("Asteroid")
local SpaceMedusa = require("SpaceMedusa")
local AsteroidExplosions = require("AsteroidExplosions")
local Bonus = require("Bonus")
local Missile = require("Missile")

-- When predicting next-frame positions, compute the distance between the
-- predicted positions using vector operations. This is clearer and less
-- error-prone than manual dx/dy + sqrt.
local function objectBounce(dt, objects, objects2, objects_to_manage, objects_to_manage2)
    for objects_moved_it = #objects_to_manage, 1, -1 do
        for objects_moved_it2 = #objects_to_manage2, 1, -1 do
            local idx1 = objects_to_manage[objects_moved_it]
            local idx2 = objects_to_manage2[objects_moved_it2]
            local speedX_Object2 = objects[idx1].velocity.x
            local speedY_Object2 = objects[idx1].velocity.y
            local speedX_Object1 = objects2[idx2].velocity.x
            local speedY_Object1 = objects2[idx2].velocity.y

            local X_posObject1 = (objects[idx1].position.x + speedX_Object1 * dt)
            local Y_posObject1 = (objects[idx1].position.y + speedY_Object1 * dt)
            local X_posObject2 = (objects2[idx2].position.x + speedX_Object2 * dt)
            local Y_posObject2 = (objects2[idx2].position.y + speedY_Object2 * dt)
            -- Build Vector2 positions for each object's predicted location,
            -- compute their difference and take the length (distance).
            local pos1 = Vector2.new(X_posObject1, Y_posObject1)
            local pos2 = Vector2.new(X_posObject2, Y_posObject2)
            local newDist = pos2:sub(pos1):length()
            -- OLD implementation (manual components):
            -- local dx = X_posObject2 - X_posObject1
            -- local dy = Y_posObject2 - Y_posObject1
            -- local newDist = math.sqrt(dx * dx + dy * dy)

            local actualDist = objects[idx1].distanceWith(objects2[idx2])

            if (newDist > actualDist) then
                objects[idx1].velocity.x = speedX_Object1
                objects[idx1].velocity.y = speedY_Object1
                objects2[idx2].velocity.x = speedX_Object2
                objects2[idx2].velocity.y = speedY_Object2
            end
        end
    end
end

-- Megabomb: destroy all asteroids as if each was hit by a missile
function CollisionManagerMegaBomb(asteroids, asteroidExplosions, bonuss, asteroidExplosionSound, vaisseaux, DEBUG_MODE)
    if vaisseaux[1] and vaisseaux[1].megaBombRequested then
        if not asteroids then return end
        for i = #asteroids, 1, -1 do
            local asteroid = asteroids[i]
            if asteroid then
                love.audio.stop(asteroidExplosionSound)
                table.insert(asteroidExplosions, AsteroidExplosions.new(asteroid.position.x, asteroid.position.y, asteroid.velocity, vaisseaux[1].MSL_PKG_QUICKER))
                if asteroid.asteroidDivision > 0 and asteroid.protection < 1 then
                    if asteroid.asteroidDivision == 2 then
                        if not vaisseaux[1].isAllWeaponFulllyUpgraded() then
                            table.insert(bonuss, Bonus.new(vaisseaux[1]))
                            bonuss[#bonuss].position.x = asteroid.position.x
                            bonuss[#bonuss].position.y = asteroid.position.y
                        end
                    end
                    for k = 1, 2 do
                        table.insert(asteroids, Asteroid.new())
                        local newAsteroid = asteroids[#asteroids]
                        newAsteroid.position.x = asteroid.position.x
                        newAsteroid.position.y = asteroid.position.y
                        newAsteroid.imageRatio = asteroid.imageRatio / 2
                        newAsteroid.recalculateImageRadius()
                        newAsteroid.asteroidDivision = asteroid.asteroidDivision - 1
                        newAsteroid.protection = newAsteroid.asteroidDivision
                    end
                    table.remove(asteroids, i)
                    love.audio.play(asteroidExplosionSound)
                else
                    asteroid.protection = asteroid.protection - 1
                    asteroid.asteroidImpact = true
                    love.audio.play(asteroidExplosionSound)
                    if asteroid.asteroidDivision < 1 and asteroid.protection < 1 then
                        table.remove(asteroids, i)
                        love.audio.play(asteroidExplosionSound)
                    end
                end
            end
        end
        if vaisseaux[1].clearMegaBombRequest then
            vaisseaux[1].clearMegaBombRequest()
        else
            vaisseaux[1].megaBombRequested = false
        end
		if not (DEBUG_MODE) then
				vaisseaux[1].megaBombUsed = true
		end
    end
end

local function findFirstCollisionSimple(list1, list2)
    local objects_to_manage = {}
    local object_number = 0
    local objects_to_manage2 = {}
    local object_number2 = 0
    local checkDone = false
    for i = 1, #list1 do
        for j = 1, #list2 do
            if not checkDone and list1[i].collisionWith(list2[j]) then
                if list1[i].nameInstance == "ASTEROID" and list2[j].nameInstance == "ASTEROID" and i == j then
                else
                    object_number = object_number + 1
                    objects_to_manage[object_number] = i
                    object_number2 = object_number2 + 1
                    objects_to_manage2[object_number2] = j
                    checkDone = true
                end
            end
        end
    end
    return objects_to_manage, object_number, objects_to_manage2, object_number2
end

function CreateAsteroidsFarAwayFromVaisseau(vaisseaux, asteroids, MAX_ASTEROIDS)
    for asteroid_to_create = 1, MAX_ASTEROIDS do
        table.insert(asteroids, Asteroid.new())
        while (vaisseaux[1].collisionWith(asteroids[asteroid_to_create], true)) do
            table.remove(asteroids, asteroid_to_create)
            table.insert(asteroids, Asteroid.new())
        end
    end
    return asteroids
end

function CreateSpaceMedusas(spaceMedusas, MAX_SPACE_MEDUSAS)
    for _ = 1, MAX_SPACE_MEDUSAS do
        table.insert(spaceMedusas, SpaceMedusa.new())
    end
    return spaceMedusas
end

-- Asteroids <-> Asteroids
function CollisionManagerAsteroids(dt, asteroids1, asteroids2)
    local objects_to_manage, object_number, objects_to_manage2, object_number2 = findFirstCollisionSimple(asteroids1, asteroids2)
    if asteroids1[objects_to_manage[object_number]] and asteroids2[objects_to_manage2[object_number2]] then
        if asteroids1[objects_to_manage[object_number]].nameInstance == "ASTEROID" and asteroids2[objects_to_manage2[object_number2]].nameInstance == "ASTEROID" then
            objectBounce(dt, asteroids1, asteroids2, objects_to_manage, objects_to_manage2)
        end
    end
end

-- Missiles <-> Asteroids
function CollisionManagerAsteroidsAndMissiles(missiles, asteroids, asteroidExplosions, bonuss, asteroidExplosionSound, vaisseaux)
    local objects_to_manage, object_number, objects_to_manage2, object_number2 = findFirstCollisionSimple(missiles, asteroids)
    if missiles[objects_to_manage[object_number]] and asteroids[objects_to_manage2[object_number2]] then
        for i = #objects_to_manage, 1, -1 do
            for j = #objects_to_manage2, 1, -1 do
                love.audio.stop(asteroidExplosionSound)
                table.insert(asteroidExplosions,
                AsteroidExplosions.new(missiles[objects_to_manage[i]].position.x,
                        missiles[objects_to_manage[i]].position.y, missiles[objects_to_manage[i]].velocity,
                        vaisseaux[1].missilePackQuicker))
                table.remove(missiles, objects_to_manage[i])
                local asteroid = asteroids[objects_to_manage2[j]]
                if asteroid.asteroidDivision > 0 and asteroid.protection < 1 then
                    if asteroid.asteroidDivision == 2 then
                        if not vaisseaux[1].isAllWeaponFulllyUpgraded() then
                            table.insert(bonuss, Bonus.new(vaisseaux[1]))
                            bonuss[#bonuss].position.x = asteroid.position.x
                            bonuss[#bonuss].position.y = asteroid.position.y
                        end
                    end
                    for k = 1, 2 do
                        table.insert(asteroids, Asteroid.new())
                        local newAsteroid = asteroids[#asteroids]
                        newAsteroid.position.x = asteroid.position.x
                        newAsteroid.position.y = asteroid.position.y
                        newAsteroid.imageRatio = asteroid.imageRatio / 2
                        newAsteroid.recalculateImageRadius()
                        newAsteroid.asteroidDivision = asteroid.asteroidDivision - 1
                        newAsteroid.protection = newAsteroid.asteroidDivision
                    end
                    table.remove(asteroids, objects_to_manage2[j])
                    love.audio.play(asteroidExplosionSound)
                else
                    asteroid.protection = asteroid.protection - 1
                    asteroid.asteroidImpact = true
                    love.audio.play(asteroidExplosionSound)
                    if asteroid.asteroidDivision < 1 and asteroid.protection < 1 then
                        table.remove(asteroids, objects_to_manage2[j])
                        love.audio.play(asteroidExplosionSound)
                    end
                end
            end
        end
    end
    -- Missiles exit screen
    local missiles_to_remove = {}
    local missile_number = 0
    for i = 1, #missiles do
        if missiles[i].nameInstance == "MISSILE" and missiles[i].missile_lost() then
            missile_number = missile_number + 1
            missiles_to_remove[missile_number] = i
        end
    end
    for i = #missiles_to_remove, 1, -1 do
        table.remove(missiles, missiles_to_remove[i])
    end
end

-- Vaisseaux <-> Asteroids
function CollisionManagerVaisseauxAndAsteroids(dt, vaisseaux, asteroids, vaisseauImpactSound)
    local objects_to_manage = {}
    local object_number = 0
    local objects_to_manage2 = {}
    local object_number2 = 0
    local checkDone = false
    local gameOver = false
    for i = 1, #vaisseaux do
        for j = 1, #asteroids do
            if not checkDone then
                if (vaisseaux[i].nameInstance == "VAISSEAU" and asteroids[j].nameInstance == "ASTEROID") then
                    if vaisseaux[i].timeShieldStart < vaisseaux[i].timeShieldStartMax then
                        if vaisseaux[i].collisionWith(asteroids[j], true) then
                            object_number = object_number + 1
                            objects_to_manage[object_number] = i
                            object_number2 = object_number2 + 1
                            objects_to_manage2[object_number2] = j
                            checkDone = true
                        end
                    else
                        if vaisseaux[i].collisionWith(asteroids[j]) then
                            object_number = object_number + 1
                            objects_to_manage[object_number] = i
                            object_number2 = object_number2 + 1
                            objects_to_manage2[object_number2] = j
                            checkDone = true
                        end
                    end
                end
            end
        end
    end
    if vaisseaux[objects_to_manage[object_number]] and asteroids[objects_to_manage2[object_number2]] then
        for i = #objects_to_manage, 1, -1 do
            for j = #objects_to_manage2, 1, -1 do
                local vaisseau = vaisseaux[objects_to_manage[object_number]]
                local asteroid = asteroids[objects_to_manage2[object_number2]]
                if vaisseau.protection > 0 then
                    objectBounce(dt, vaisseaux, asteroids, objects_to_manage, objects_to_manage2)
                    if vaisseau.timeShieldStart < vaisseau.timeShieldStartMax then
                    else
                        vaisseau.protection = vaisseau.protection - 1
                        love.audio.play(vaisseauImpactSound)
                    end
                    vaisseau.vaisseauImpact = true
                    love.audio.play(vaisseauImpactSound)
                else
                    table.remove(vaisseaux, objects_to_manage[i])
                    gameOver = true
                    return gameOver
                end
            end
        end
    end
    return false
end

-- Vaisseaux <-> Bonus
function CollisionManagerVaisseauxAndBonus(dt, level, vaisseaux, bonuss, bonusCollectSound)
    local objects_to_manage, object_number, objects_to_manage2, object_number2 = findFirstCollisionSimple(vaisseaux, bonuss)
    if vaisseaux[objects_to_manage[object_number]] and bonuss[objects_to_manage2[object_number2]] then
        for i = #objects_to_manage, 1, -1 do
            for j = #objects_to_manage2, 1, -1 do
                local vaisseau = vaisseaux[objects_to_manage[object_number]]
                local bonus = bonuss[objects_to_manage2[object_number2]]

                local function upgradePack(bonusTypeMuch, bonusType, vaisseauField, vaisseauTypeStd, vaisseauType, vaisseauTypeMuch)
                    if bonus.bonus == bonusTypeMuch or bonus.bonus == bonusType then
                        if vaisseau[vaisseauField] == vaisseau[vaisseauType] then
                            vaisseau[vaisseauField] = vaisseau[vaisseauTypeMuch]
                        elseif vaisseau[vaisseauField] == vaisseau[vaisseauTypeStd] then
                            vaisseau[vaisseauField] = vaisseau[vaisseauType]
                        end
                    end
                end
                upgradePack(bonus.MSL_PKG_MUCH_QUICKER, bonus.MSL_PKG_QUICKER, "missilePackQuicker", "MSL_PKG_STD", "MSL_PKG_QUICKER", "MSL_PKG_MUCH_QUICKER")
                upgradePack(bonus.MSL_PKG_MUCH_BIGGER, bonus.MSL_PKG_BIGGER, "missilePackBigger", "MSL_PKG_STD", "MSL_PKG_BIGGER", "MSL_PKG_MUCH_BIGGER")
                upgradePack(bonus.MSL_PKG_MUCH_LATERAL, bonus.MSL_PKG_LATERAL, "missilePackLateral", "MSL_PKG_STD", "MSL_PKG_LATERAL", "MSL_PKG_MUCH_LATERAL")

                if bonus.bonus == bonus.MSL_LASER_SIGHT then
                    vaisseau.missileLaserSight = vaisseau.MSL_LASER_SIGHT 
                end
                if bonus.bonus == bonus.SHIELD then
                    if not vaisseau.timeShieldInfinite then
                        vaisseau.timeShieldStartMax = 15 -- 15 seconds
                        vaisseau.activateShield()
                    end
                end
                if bonus.bonus == bonus.MSL_SINUS then
                    vaisseau.missileSinus = vaisseau.MSL_SINUS
                end
                love.audio.play(bonusCollectSound)
                table.remove(bonuss, objects_to_manage2[j])
            end
        end
    end
    -- Bonus lifetime
    local bonuss_to_remove = {}
    local bonus_number = 0
    for i = 1, #bonuss do
        if bonuss[i].nameInstance == "BONUS" and bonuss[i].checkLifeTimeFinished() then
            bonus_number = bonus_number + 1
            bonuss_to_remove[bonus_number] = i
        end
    end
    for i = #bonuss_to_remove, 1, -1 do
        table.remove(bonuss, bonuss_to_remove[i])
    end
end
