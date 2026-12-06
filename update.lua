require("utils")

local KEY_TIMER_LIMIT = 10/60               -- tempo key push (converted to seconds)
local weaponCycleLateral = 0
local weaponCycleBigger = 0
local weaponCycleQuicker = 0
local weaponCycleLaserSight = 0
local weaponCycleSinus = 0
local weaponCycleShield = 0

local shoot_Pulse = false
local shootMachineGun_Pulse = false
local shootMuchMachineGun_Pulse = false

local keyTimerCounter = 0
local shootTimerCounter = 0
local shootMachineGunTimerCounter = 0
local shootMuchMachineGunTimerCounter = 0

local selectWeaponBar = 1

function timerPulse(dt, updateTimerCounterSpecific, timerLimit)
    updateTimerCounterSpecific = updateTimerCounterSpecific + dt
    if (updateTimerCounterSpecific > timerLimit) then
        return 0 , true
    else
        return updateTimerCounterSpecific  , false
    end
end

function timerUpdate(dt, vaisseaux)
    -- updateTimer = updateTimer + (1+dt)

    keyTimerCounter, key_Pulse = timerPulse(dt, keyTimerCounter, KEY_TIMER_LIMIT)

    if (vaisseaux[1] ~= nil) then
        shootTimerCounter, shoot_Pulse = timerPulse(dt, shootTimerCounter,
            vaisseaux[1].SHOOT_TIMER_LIMIT)
        shootMachineGunTimerCounter, shootMachineGun_Pulse = timerPulse(dt,
            shootMachineGunTimerCounter, vaisseaux[1].SHOOT_MACHINE_GUN_TIMER_LIMIT)
        shootMuchMachineGunTimerCounter, shootMuchMachineGun_Pulse = timerPulse(dt,
            shootMuchMachineGunTimerCounter, vaisseaux[1].SHOOT_MUCH_MACHINE_GUN_TIMER_LIMIT)
        
        -- timers for muzzle flash and impact are handled inside vaisseau.update(dt)
    end
 end

function keyboardMenuUpdate(DEBUG_MODE, menu, toggleDebug, creditsSound)
    local menuSize = #menu.values

    -- MENU KEYBOARD UPDATE
    if keyboardWasPressed("up") or gamepadWasPressed('dpup') or gamepadAxisValue('lefty') < -0.5 then
            menu.positionMenu = menu.positionMenu - 1
    elseif keyboardWasPressed("down") or gamepadWasPressed('dpdown') or gamepadAxisValue('lefty') > 0.5 then
            menu.positionMenu = menu.positionMenu + 1
    end

    if menu.positionMenu > menuSize then
        menu.positionMenu = 1
    elseif menu.positionMenu < 1 then
        menu.positionMenu = menuSize
    end

    -- If currently on the GRAPHIC_SCALE menu, change graphics immediately with left/right
    if (menu.values[menu.positionMenu].label == menu.values.GRAPHIC_SCALE.label) then
        if keyboardWasPressed("left") or gamepadAxisValue('leftx') < -0.5 or gamepadWasPressed('dpleft') then
                GraphicsScaleChoiceIndex = GraphicsScaleChoiceIndex - 1
                if GraphicsScaleChoiceIndex < 1 then GraphicsScaleChoiceIndex = #GraphicsScaleOptions end
        elseif keyboardWasPressed("right") or gamepadAxisValue('leftx') > 0.5 or gamepadWasPressed('dpright') then
                GraphicsScaleChoiceIndex = GraphicsScaleChoiceIndex + 1
                if GraphicsScaleChoiceIndex > #GraphicsScaleOptions then GraphicsScaleChoiceIndex = 1 end
        end
    end

    -- Note: MUSIC is now toggled with Space/A (no left/right selection)

    if keyboardWasPressed("space") or gamepadWasPressed('a') then
        menu.startUpdateTitleRebound()
        if (menu.values[menu.positionMenu].label == menu.values.START.label) then
            menu.selectionMenu = menu.values.START.label
        end
        if (menu.values[menu.positionMenu].label == menu.values.TUTO_PAD.label) then
            menu.selectionMenu = menu.values.TUTO_PAD.label
        end
        if (menu.values[menu.positionMenu].label == menu.values.TUTO.label) then
            menu.selectionMenu = menu.values.TUTO.label
        end
        if (menu.values[menu.positionMenu].label == menu.values.TOGGLE_DEBUG.label) then
                if (toggleDebug == true) then
                    toggleDebug = false
                else
                    toggleDebug = true
                end
        end
        if (menu.values[menu.positionMenu].label == menu.values.GRAPHIC_SCALE.label) then
                applyGraphicsChoice()
        end
        if (menu.values[menu.positionMenu].label == menu.values.MUSIC.label) then
                -- toggle between ON and OFF
                MusicChoiceIndex = MusicChoiceIndex + 1
                if MusicChoiceIndex > #MusicOptions then MusicChoiceIndex = 1 end
                applyMusicChoice()
        end
        
        if (menu.values[menu.positionMenu].label == menu.values.CREDITS.label) then
            menu.selectionMenu = menu.values.CREDITS.label
            -- creditsSound:setVolume(0.4)
            creditsSound:seek(0)  -- restart the sound from the beginning
            menu.startCredits() -- reset the credits scroll position
            love.audio.play(creditsSound)
        end
        if (menu.values[menu.positionMenu].label == menu.values.QUIT.label) then
            love.event.quit()
        end
    end

    if love.keyboard.isDown("escape")then
        love.event.quit()
    end
    return DEBUG_MODE, toggleDebug, creditsSound
end

function keyboardUpdate(vaisseaux, missiles, DEBUG_MODE, menu, level, toggleDebug, gameSound, shootSound, dt)
    if love.keyboard.isDown("q") or gamepadIsDown('guide') or gamepadIsDown('start') then -- restart game
        if gameSound ~= nil then
            love.audio.stop(gameSound)
        end
        menu.selectionMenu = menu.MENU
        level.levelNumber = 0
        level.levelDone = false

        love.load()
        love.update(dt)
    end

    -- input-handling leaves per-frame updates to the vaisseau.update(dt)
    -- VAISSEAU KEYBOARD UPDATE
    if (vaisseaux[1] ~= nil) then
        -- rotation: right/left keys OR left stick horizontal OR dpad left/right
        if love.keyboard.isDown("right") or gamepadAxisValue('leftx') > 0.5 then
            vaisseaux[1].rotate(true, dt)
        elseif love.keyboard.isDown("left") or gamepadAxisValue('leftx') < -0.5 then
            vaisseaux[1].rotate(false, dt)
        else
            vaisseaux[1].rotateRightorLeft = "neutral"
        end
        -- forward/back: up/down keys OR triggers (right trigger = forward, left trigger = backward) OR left stick vertical OR dpad
        local rt = gamepadAxisValue('triggerright', 'righttrigger', 'rtrigger', 'triggerright')
        local lt = gamepadAxisValue('triggerleft', 'lefttrigger', 'ltrigger')
        if love.keyboard.isDown("up") or rt > 0.3 or gamepadAxisValue('lefty') < -0.5 then
            vaisseaux[1].accelerate(dt, vaisseaux[1].speed, vaisseaux[1].accelerationMax)
        elseif love.keyboard.isDown("down") or lt > 0.3 or gamepadAxisValue('lefty') > 0.5 then
            vaisseaux[1].accelerateBack(dt, vaisseaux[1].speed, vaisseaux[1].accelerationMax)
        elseif love.keyboard.isDown("s") or gamepadIsDown('leftshoulder') or gamepadIsDown('rightshoulder') then
            vaisseaux[1].accelerateBack(dt, 0, 0.1)
            vaisseaux[1].accelerateFWorWW = "neutral"
        else
            vaisseaux[1].accelerateFWorWW = "neutral"
        end
        if keyboardWasPressed("c") or gamepadWasPressed('dpright') then
                selectWeaponBar = selectWeaponBar + 1
                if selectWeaponBar > 6 then selectWeaponBar = 1 end
                vaisseaux[1].selectWeaponBar = selectWeaponBar
        elseif keyboardWasPressed("w") or gamepadWasPressed('dpleft') then
                selectWeaponBar = selectWeaponBar - 1
                if selectWeaponBar < 1 then selectWeaponBar = 6 end
                vaisseaux[1].selectWeaponBar = selectWeaponBar
        end
        if (toggleDebug == true) then
            if keyboardWasPressed("d") or gamepadWasPressed('dpdown') then
                    if DEBUG_MODE == true then
                        DEBUG_MODE = false
                    elseif DEBUG_MODE == false then
                        DEBUG_MODE = true
                    end
            elseif selectWeaponBar == 1 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleLateral = weaponCycleLateral + 1
                    if (weaponCycleLateral > 2) then weaponCycleLateral = 0 end
                    if (weaponCycleLateral == 0) then vaisseaux[1].missilePackLateral = vaisseaux[1].MSL_PKG_STD end
                    if (weaponCycleLateral == 1) then vaisseaux[1].missilePackLateral = vaisseaux[1].MSL_PKG_LATERAL end
                    if (weaponCycleLateral == 2) then vaisseaux[1].missilePackLateral = vaisseaux[1]
                        .MSL_PKG_MUCH_LATERAL end
            elseif selectWeaponBar == 2 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleBigger = weaponCycleBigger + 1
                    if (weaponCycleBigger > 2) then weaponCycleBigger = 0 end
                    if (weaponCycleBigger == 0) then vaisseaux[1].missilePackBigger = vaisseaux[1].MSL_PKG_STD end
                    if (weaponCycleBigger == 1) then vaisseaux[1].missilePackBigger = vaisseaux[1].MSL_PKG_BIGGER end
                    if (weaponCycleBigger == 2) then vaisseaux[1].missilePackBigger = vaisseaux[1].MSL_PKG_MUCH_BIGGER end
            elseif selectWeaponBar == 3 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleQuicker = weaponCycleQuicker + 1
                    if (weaponCycleQuicker > 2) then weaponCycleQuicker = 0 end
                    if (weaponCycleQuicker == 0) then vaisseaux[1].missilePackQuicker = vaisseaux[1].MSL_PKG_STD end
                    if (weaponCycleQuicker == 1) then vaisseaux[1].missilePackQuicker = vaisseaux[1].MSL_PKG_QUICKER end
                    if (weaponCycleQuicker == 2) then vaisseaux[1].missilePackQuicker = vaisseaux[1]
                        .MSL_PKG_MUCH_QUICKER end
            elseif selectWeaponBar == 4 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleLaserSight = weaponCycleLaserSight + 1
                    if (weaponCycleLaserSight > 1) then weaponCycleLaserSight = 0 end
                    if (weaponCycleLaserSight == 0) then vaisseaux[1].missileLaserSight = vaisseaux[1].MSL_PKG_STD end
                    if (weaponCycleLaserSight == 1) then vaisseaux[1].missileLaserSight = vaisseaux[1].MSL_LASER_SIGHT end
            elseif selectWeaponBar == 5 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleSinus = weaponCycleSinus + 1
                    if (weaponCycleSinus > 1) then weaponCycleSinus = 0 end
                    if (weaponCycleSinus == 0) then vaisseaux[1].missileSinus = vaisseaux[1].MSL_PKG_STD end
                    if (weaponCycleSinus == 1) then vaisseaux[1].missileSinus = vaisseaux[1].MSL_SINUS end
            elseif selectWeaponBar == 6 and (keyboardWasPressed("x") or gamepadWasPressed('dpup')) then
                    weaponCycleShield = weaponCycleShield + 1
                    if (weaponCycleShield > 1) then weaponCycleShield = 0 end
                    if (weaponCycleShield == 0) then vaisseaux[1].activateShield(false) end-- deactivate infinite shield
                    if (weaponCycleShield == 1) then vaisseaux[1].activateShield(true) end-- activate infinite shield
            end
        end

        -- Manage timer of shoot
        local shoot_timer_pulse_to_use = shoot_Pulse
        if (vaisseaux[1].missilePackQuicker == vaisseaux[1].MSL_PKG_QUICKER) then
            shoot_timer_pulse_to_use = shootMachineGun_Pulse
        elseif (vaisseaux[1].missilePackQuicker == vaisseaux[1].MSL_PKG_MUCH_QUICKER) then
            shoot_timer_pulse_to_use = shootMuchMachineGun_Pulse
        end

        local missileType = { vaisseaux[1].MSL_PKG_STD, vaisseaux[1].missilePackBigger, vaisseaux[1].missilePackQuicker,
            vaisseaux[1].missileSinus }

        if love.keyboard.isDown("space") or gamepadIsDown('a') then
            if (shoot_timer_pulse_to_use) then
                if (vaisseaux[1].missilePackLateral == vaisseaux[1].MSL_PKG_STD) then
                    love.audio.stop(shootSound)
                    local missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    love.audio.play(shootSound)
                end
                if (vaisseaux[1].missilePackLateral == vaisseaux[1].MSL_PKG_LATERAL) then
                    love.audio.stop(shootSound)
                    missileType = { vaisseaux[1].LEFT, vaisseaux[1].missilePackBigger, vaisseaux[1].missilePackQuicker,
                        vaisseaux[1].missileSinus }
                    local missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    missileType = { vaisseaux[1].RIGHT, vaisseaux[1].missilePackBigger, vaisseaux[1].missilePackQuicker,
                        vaisseaux[1].missileSinus }
                    missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    love.audio.play(shootSound)
                end
                if (vaisseaux[1].missilePackLateral == vaisseaux[1].MSL_PKG_MUCH_LATERAL) then
                    love.audio.stop(shootSound)
                    missileType = { vaisseaux[1].MSL_PKG_STD, vaisseaux[1].missilePackBigger, vaisseaux[1]
                        .missilePackQuicker, vaisseaux[1].missileSinus }
                    local missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    missileType = { vaisseaux[1].LEFT, vaisseaux[1].missilePackBigger, vaisseaux[1].missilePackQuicker,
                        vaisseaux[1].missileSinus }
                    missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    missileType = { vaisseaux[1].RIGHT, vaisseaux[1].missilePackBigger, vaisseaux[1].missilePackQuicker,
                        vaisseaux[1].missileSinus }
                    missile = vaisseaux[1].shoot(missileType)
                    table.insert(missiles, missile)
                    love.audio.play(shootSound)
                end
            end
        end

        if keyboardWasPressed("b") or gamepadWasPressed('b') then
            if vaisseaux[1] and vaisseaux[1].megaBombWeapon then
                vaisseaux[1].megaBombWeapon(DEBUG_MODE or toggleDebug)
            end
        end


        -- move and particle updates are handled in vaisseau.update(dt) from main loop
    end
    return DEBUG_MODE, gameSound
end


function asteroidsUpdate(dt, asteroids)
    for asteroids_it = 1, #asteroids do
        if asteroids[asteroids_it].update then
            asteroids[asteroids_it].update(dt)
        else
            asteroids[asteroids_it].move(dt)
            asteroids[asteroids_it].rotate(asteroids[asteroids_it].CLOCKWISE, dt)
        end
    end
end

function spaceMedusasUpdate(dt, spaceMedusas)
    for spaceMedusas_it = 1, #spaceMedusas do
        if spaceMedusas[spaceMedusas_it].update then
            spaceMedusas[spaceMedusas_it].update(dt)
        else
            spaceMedusas[spaceMedusas_it].move(dt)
        end
    end
end

function missilesUpdate(dt, vaisseaux, missiles)
    for missiles_it = 1, #missiles do
        if missiles[missiles_it].update then
            missiles[missiles_it].update(dt, vaisseaux and vaisseaux[1] or nil)
        else
            missiles[missiles_it].accelerate(dt, vaisseaux[1].missileSpeedMax, vaisseaux[1].missileAccelerationMax)
            missiles[missiles_it].move(dt)
        end
    end
end

function updateGameEntities(dt, asteroids, spaceMedusas, missiles, vaisseaux)
    asteroidsUpdate(dt, asteroids)
    spaceMedusasUpdate(dt, spaceMedusas)
    missilesUpdate(dt, vaisseaux, missiles)
    if vaisseaux[1].update then
        vaisseaux[1].update(dt)
    end
end

function updateMegaBombEffects(dt, megaBombEffects)
    for megaBombEffect_it = #megaBombEffects, 1, -1 do
        local effect = megaBombEffects[megaBombEffect_it]
        if effect then
            local result = effect:update(dt)
            if result == "kill" then
                table.remove(megaBombEffects, megaBombEffect_it)
            end
        end
    end
end

function updateAsteroidExplosions(dt, asteroidExplosions)
    local removeAsteroidExplosionNumber = nil
    for asteroDivExplosion_it = 1, #asteroidExplosions do
        local explosion = asteroidExplosions[asteroDivExplosion_it]
        if explosion.asteroDivisionExplosion == false then
            removeAsteroidExplosionNumber = asteroDivExplosion_it
        end
        explosion.particlesExplosionLifeDurationUpdate(dt)
        explosion.particlesAsteroDivExplosionUpdate(dt)
        if explosion.update then
            explosion.update(dt)
        end
    end
    if removeAsteroidExplosionNumber ~= nil then
        table.remove(asteroidExplosions, removeAsteroidExplosionNumber)
    end
end
