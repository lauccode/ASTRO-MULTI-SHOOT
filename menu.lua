Menu = {}
Menu.new = function()
    local self = {}

    local START_str = "START"
    local GAMEPAD_SHORTCUTS_str = "GAMEPAD SHORTCUTS"
    local KEYBOARD_SHORTCUTS_AND_BONUS_str = "KEYBOARD SHORTCUTS AND BONUS"
    local GRAPHIC_SCALE_str = "GRAPHIC SCALE"
    local MUSIC_str = "MUSIC"
    local TOGGLE_DEBUG_str = "TOGGLE DEBUG"
    local CREDITS_str = "CREDITS"
    local QUIT_str = "QUIT"

    self.values = {
        START = { id = 1, label = START_str },
        TUTO_PAD = { id = 2, label = GAMEPAD_SHORTCUTS_str },
        TUTO = { id = 3, label = KEYBOARD_SHORTCUTS_AND_BONUS_str },
        GRAPHIC_SCALE = { id = 4, label = GRAPHIC_SCALE_str },
        MUSIC = { id = 5, label = MUSIC_str },
        TOGGLE_DEBUG = { id = 6, label = TOGGLE_DEBUG_str },
        CREDITS = { id = 7, label = CREDITS_str },
        QUIT = { id = 8, label = QUIT_str },

        -- numeric entry
        [1] = { label = START_str },
        [2] = { label = GAMEPAD_SHORTCUTS_str },
        [3] = { label = KEYBOARD_SHORTCUTS_AND_BONUS_str },
        [4] = { label = GRAPHIC_SCALE_str },
        [5] = { label = MUSIC_str },
        [6] = { label = TOGGLE_DEBUG_str },
        [7] = { label = CREDITS_str },
        [8] = { label = QUIT_str }
    }

    self.MENU = "menu"
    self.GAMEOVER = "gameover"
    self.CONGRATULATION = "congratulation"
    self.positionMenu = 1
    self.PRESENT_STAGE = "present stage"
    self.isPresentStageDone = false

    local offsetPrintCreditsStart = 0
    local offsetPrintCreditsEnd = 0
    local offsetPrintCredits = offsetPrintCreditsStart
    local horizontalTitlePosition = 15
    local verticalTitlePosition = -100
    local GRAVITY = 10 / 60
    local verticalAcceleration = GRAVITY
    local FINAL_TITLE_POSITION = 60
    local updateTitleReboundFinished = false
    local reboundTimer = 0
    self.timerPresentStage = 1

    self.selectionMenu = self.MENU

    local function ratioPosition(timer, timeOfmove)
        timer = timer % timeOfmove
        return (math.sin((math.pi / (2 * timeOfmove)) * timer))
    end

    local function drawParticlesTS(particlesTransitionStage)
        particlesTransitionStage:setParticleLifetime(3, 3) -- Particles live at least 3s and at most 3s.
        particlesTransitionStage:setEmissionRate(150)
        particlesTransitionStage:setSizeVariation(1)
        particlesTransitionStage:setLinearAcceleration(-30, -30, 30, 30)     -- Random movement in all directions.
        particlesTransitionStage:setSpeed(100, 500)                          -- min,max
        particlesTransitionStage:setSizes(1, 0.1)
        particlesTransitionStage:setDirection((2 * math.pi) * math.random()) -- radians

        love.graphics.draw(particlesTransitionStage, SCREEN_WIDTH * 0.5, SCREEN_HIGH * 0.5)
    end

    function self.updatePresentStage(dt)
        self.timerPresentStage   = self.timerPresentStage + (dt*60)
	end

    function self.startPresentStage(gameSound, particlesTransitionStage)
        if gameSound ~= nil then
            love.audio.stop(gameSound)
        end
        if particlesTransitionStage == nil then
            particlesTransitionStage = love.graphics.newParticleSystem(Assets.images.star, 450)
        end
        self.selectionMenu = self.PRESENT_STAGE
        self.timerPresentStage = 1
        return particlesTransitionStage
    end

    function self.updateMainMenu(selection, dt, debugMode, toggleDebug, creditsSound)
        if selection == self.MENU then
            self.updateTitleRebound(dt)
            return keyboardMenuUpdate(debugMode, self, toggleDebug, creditsSound)
        end
        return debugMode, toggleDebug, creditsSound
    end

    function self.updatePresentStageScreen(selection, dt, particlesTransitionStage)
        if selection == self.PRESENT_STAGE then
            self.updatePresentStage(dt)
            particlesTransitionStage:update(dt)
            if keyboardWasPressed("space") or gamepadWasPressed('a') then
                particlesTransitionStage = nil
                self.isPresentStageDone = true
                self.selectionMenu = self.values.START.label
            end
        end
        return particlesTransitionStage
    end

    function self.updateTutorialScreen(selection)
        if selection == self.values.TUTO_PAD.label or selection == self.values.TUTO.label then
            if keyboardWasPressed("space") or gamepadWasPressed('a') then
                self.selectionMenu = self.MENU
            end
        end
    end

    function self.updateCreditsScreen(selection, dt, creditsSound)
        if selection == self.values.CREDITS.label then
            self.updateResetOffsetPrintCreditsStart(dt)
            if keyboardWasPressed("space") or gamepadWasPressed('a') then
                self.selectionMenu = self.MENU
                love.audio.stop(creditsSound)
            end
        end
    end

    function self.updateEndScreenMenu(selection)
        if selection == self.GAMEOVER or selection == self.CONGRATULATION then
            if keyboardWasPressed("space") or gamepadWasPressed('a') then
                self.selectionMenu = self.MENU
                return true
            end
        end
        return false
    end

    function self.updateMenuScreens(dt, debugMode, toggleDebug, creditsSound, particlesTransitionStage)
        local selection = self.selectionMenu
        debugMode, toggleDebug, creditsSound = self.updateMainMenu(selection, dt, debugMode, toggleDebug, creditsSound)
        particlesTransitionStage = self.updatePresentStageScreen(selection, dt, particlesTransitionStage)
        local restartRequested = self.updateEndScreenMenu(selection)
        self.updateTutorialScreen(selection)
        self.updateCreditsScreen(selection, dt, creditsSound)
        return debugMode, toggleDebug, creditsSound, particlesTransitionStage, restartRequested
    end

    function self.presentStage(levelNumberForMenu, particlesTransitionStage, fontNerd10)
        local X_text_position    = 1
        local timeMove           = 120 -- 2 sec
        local textStartS1        = ((3 * SCREEN_WIDTH) / 4)
        local textArrivedS1      = (SCREEN_WIDTH / 4)
        local textDistanceMoveS1 = ((3 * SCREEN_WIDTH) / 4)
        local textStartS2        = textArrivedS1
        local textArrivedS2      = 0
        local textDistanceMoveS2 = 4 * ((SCREEN_WIDTH) / 4)

        particlesTransitionStage = drawParticlesTS(particlesTransitionStage)

        love.graphics.setColor(255, 0, 0) -- red
        if (self.timerPresentStage < timeMove) then
            X_text_position = textArrivedS1 + textStartS1 -
                ((ratioPosition(self.timerPresentStage, timeMove) * textDistanceMoveS1))
        elseif (self.timerPresentStage >= timeMove and self.timerPresentStage < timeMove * 2) then
            X_text_position = textArrivedS1
        elseif (self.timerPresentStage >= timeMove * 2 and self.timerPresentStage < timeMove * 3) then
            X_text_position = textArrivedS2 + textStartS2 -
                ((ratioPosition(self.timerPresentStage, timeMove) * textDistanceMoveS2))
        elseif (self.timerPresentStage >= timeMove * 3) then
            self.timerPresentStage = 1
            X_text_position = textArrivedS1 + textStartS1 -
                ((ratioPosition(self.timerPresentStage, timeMove) * textDistanceMoveS1))
        end

        if (levelNumberForMenu == 1) then
            love.graphics.print("YOU WILL START STAGE " .. tostring(levelNumberForMenu), X_text_position, SCREEN_HIGH / 3)
        else
            love.graphics.print(
                "STAGE " ..
                tostring(levelNumberForMenu - 1) .. " CLEAR - PREPARE TO STAGE " .. tostring(levelNumberForMenu),
                X_text_position, SCREEN_HIGH / 3)
        end
        love.graphics.setFont(Assets.fonts.nerd14)
        love.graphics.print("Press 'space' or Gamepad (A) to start when you are ready to fight", SCREEN_WIDTH / 8, SCREEN_HIGH / 2 + 30)
        love.graphics.setColor(255, 255, 255, 255) -- reset
    end

    function self.startUpdateTitleRebound()
        updateTitleReboundFinished = false
        reboundTimer = 0
        verticalTitlePosition = -100
        verticalAcceleration = GRAVITY
    end

    function self.updateTitleRebound(dt)
        if (reboundTimer < 17) then
            reboundTimer = reboundTimer + dt
            if ((verticalTitlePosition + verticalAcceleration*60*dt)> FINAL_TITLE_POSITION) then
                verticalAcceleration = -verticalAcceleration * 0.9
            else
                verticalAcceleration = verticalAcceleration + GRAVITY*60*dt
            end
            verticalTitlePosition = verticalTitlePosition + verticalAcceleration*60*dt
            updateTitleReboundFinished = false
        else
            updateTitleReboundFinished = true
        end
    end

    local function menuItemDraw(positionMenu,expectedMenu, offsetPrint)
        local OFF_SET_PRINT_DRAW = 12
        local menuItem = self.values[expectedMenu].label
        local locked = (positionMenu == expectedMenu) and true or false

        if (locked == true) then
            love.graphics.setColor(255, 0, 0)          -- red
            love.graphics.print("> " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
            love.graphics.setColor(255, 255, 255, 255) -- reset
        else
            love.graphics.print("  " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
        end
        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW
        return offsetPrint
    end

    local function menuItemDrawToggle(positionMenu,expectedMenu, offsetPrint, toggleDebug)
        local OFF_SET_PRINT_DRAW = 12
        local menuItem = self.values[expectedMenu].label
        local locked = (positionMenu == expectedMenu) and true or false

        if (locked == true) then
            love.graphics.setColor(255, 0, 0)          -- red
            love.graphics.print("> ".. tostring(menuItem) , SCREEN_WIDTH / 2,
                SCREEN_HIGH / 2 + offsetPrint)
            if(toggleDebug == true) then
                love.graphics.setColor(0, 255, 0) -- green
            else
                love.graphics.setColor(255, 0, 0) -- red
            end
            love.graphics.print("" .. (toggleDebug and "ON" or "OFF"), (SCREEN_WIDTH+260) / 2,
                SCREEN_HIGH / 2 + offsetPrint)
            love.graphics.setColor(255, 255, 255, 255) -- reset
        else
            love.graphics.print("  ".. tostring(menuItem) , SCREEN_WIDTH / 2,
                SCREEN_HIGH / 2 + offsetPrint)
            if(toggleDebug == true) then
                love.graphics.setColor(0, 255, 0) -- green
            else
                love.graphics.setColor(255, 0, 0) -- red
            end
            love.graphics.print("" .. (toggleDebug and "ON" or "OFF"), (SCREEN_WIDTH+260) / 2,
                SCREEN_HIGH / 2 + offsetPrint)
            love.graphics.setColor(255, 255, 255, 255) -- reset
        end

        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW
        return offsetPrint
    end

    local function menuItemDrawScale(positionMenu, expectedMenu, offsetPrint)
        local OFF_SET_PRINT_DRAW = 12
        local menuItem = self.values[expectedMenu].label
        local locked = (positionMenu == expectedMenu) and true or false

        if (locked == true) then
            love.graphics.setColor(255, 0, 0)          -- red
            love.graphics.print("> " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
            love.graphics.setColor(255, 255, 255, 255) -- reset
            -- print current selected option name on the right
            if GraphicsScaleOptions ~= nil and GraphicsScaleOptions[GraphicsScaleChoiceIndex] ~= nil then
                love.graphics.setColor(0, 0, 255)          -- bleu
                love.graphics.print("" .. GraphicsScaleOptions[GraphicsScaleChoiceIndex].name, (SCREEN_WIDTH+260) / 2,
                SCREEN_HIGH / 2 + offsetPrint)
                love.graphics.setColor(255, 255, 255, 255) -- reset
            end
        else
            love.graphics.print("  " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
            if GraphicsScaleOptions ~= nil and GraphicsScaleOptions[GraphicsScaleChoiceIndex] ~= nil then
                love.graphics.setColor(0, 0, 255)          -- bleu
                love.graphics.print("" .. GraphicsScaleOptions[GraphicsScaleChoiceIndex].name, (SCREEN_WIDTH+260) / 2,
                    SCREEN_HIGH / 2 + offsetPrint)
                love.graphics.setColor(255, 255, 255, 255) -- reset
            end
        end

        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW
        return offsetPrint
    end

    local function menuItemDrawMusic(positionMenu, expectedMenu, offsetPrint)
        local OFF_SET_PRINT_DRAW = 12
        local menuItem = self.values[expectedMenu].label
        local locked = (positionMenu == expectedMenu) and true or false

        if (locked == true) then
            love.graphics.setColor(255, 0, 0)          -- red
            love.graphics.print("> " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
            if MusicOptions ~= nil and MusicOptions[MusicChoiceIndex] ~= nil then
                if MusicOptions[MusicChoiceIndex] == "ON" then
                    love.graphics.setColor(0, 255, 0) -- green
                else
                    love.graphics.setColor(255, 0, 0) -- red
                end
                love.graphics.print("" .. MusicOptions[MusicChoiceIndex], (SCREEN_WIDTH+260) / 2,
                    SCREEN_HIGH / 2 + offsetPrint)
                love.graphics.setColor(255, 255, 255, 255) -- reset
            end
        else
            love.graphics.print("  " .. tostring(menuItem), SCREEN_WIDTH / 2, SCREEN_HIGH / 2 + offsetPrint)
            if MusicOptions ~= nil and MusicOptions[MusicChoiceIndex] ~= nil then
                if MusicOptions[MusicChoiceIndex] == "ON" then
                    love.graphics.setColor(0, 255, 0) -- green
                else
                    love.graphics.setColor(255, 0, 0) -- red
                end
                love.graphics.print("" .. MusicOptions[MusicChoiceIndex], (SCREEN_WIDTH+260) / 2,
                    SCREEN_HIGH / 2 + offsetPrint)
                love.graphics.setColor(255, 255, 255, 255) -- reset
            end
        end

        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW
        return offsetPrint
    end

    function self.draw(toggleDebug, fontVT12)
        local offsetPrint = -50
        local OFF_SET_PRINT_DRAW = 12

        MenuPng = love.graphics.newImage("backgroud/background_vaisseau-512x512.png")
        love.graphics.draw(MenuPng, 0, 0, 0)

        -- TODO: add projectX effect
        -- if rebound finished, add missile image to know calculation is stopped
        TitlePng = love.graphics.newImage("sprites/title.png")
        if(updateTitleReboundFinished) then
            MissilePng = love.graphics.newImage("sprites/missile.png")
            local xMsgPosition = horizontalTitlePosition + TitlePng:getWidth() + 20
            local yMsgPosition = verticalTitlePosition + (TitlePng:getHeight() / 2) - MissilePng:getHeight() / 2
            love.graphics.draw(MissilePng, xMsgPosition, yMsgPosition, 0, 7 / 10, 7 / 10)
        end
        love.graphics.draw(TitlePng, horizontalTitlePosition, verticalTitlePosition, 0)
        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW * 2

        -- keep to debug updateTitleReboundFinished
        -- love.graphics.print("Vertical acceleration : " .. tostring(verticalAcceleration), 50, 50)
        -- love.graphics.print("Rebound time          : " .. tostring(reboundTimer), 50, 60)

        offsetPrint = menuItemDraw(self.positionMenu, self.values.START.id, offsetPrint)
        offsetPrint = menuItemDraw(self.positionMenu, self.values.TUTO_PAD.id, offsetPrint)
        offsetPrint = menuItemDraw(self.positionMenu, self.values.TUTO.id, offsetPrint)
        offsetPrint = menuItemDrawScale(self.positionMenu , self.values.GRAPHIC_SCALE.id, offsetPrint)
        offsetPrint = menuItemDrawMusic(self.positionMenu , self.values.MUSIC.id, offsetPrint)
        offsetPrint = menuItemDrawToggle(self.positionMenu, self.values.TOGGLE_DEBUG.id, offsetPrint, toggleDebug)
        offsetPrint = menuItemDraw(self.positionMenu , self.values.CREDITS.id, offsetPrint)
        offsetPrint = menuItemDraw(self.positionMenu , self.values.QUIT.id, offsetPrint)

        offsetPrint = offsetPrint - OFF_SET_PRINT_DRAW

        love.graphics.setFont(Assets.fonts.vt12)
        love.graphics.print("Keyboard: Arrow keys to move/change and space to select or ON/OFF", SCREEN_WIDTH / 4,
            SCREEN_HIGH - offsetPrint)
        offsetPrint = offsetPrint + OFF_SET_PRINT_DRAW
        love.graphics.print("Gamepad:  left stick to move/change and (A) button to select or ON/OFF", SCREEN_WIDTH / 4,
            SCREEN_HIGH - offsetPrint)
    end

    function self.updateResetOffsetPrintCreditsStart(dt)
        offsetPrintCreditsStart = offsetPrintCreditsStart - (0.5*dt*60)
        if (offsetPrintCreditsEnd < -(SCREEN_HIGH)) then
            offsetPrintCreditsStart = 0
        end
    end

    -- call this when entering the credits screen to restart from the beginning
    function self.startCredits()
        offsetPrintCreditsStart = 0
        offsetPrintCredits = offsetPrintCreditsStart
    end

    local function printNextCredit(stringToPrint, setRedColor)
        local OFF_SET_PRINT_CREDITS = 10
        local HORIZONTAL_POSITION = 50
        local MAX_CREDIT_WIDTH = SCREEN_WIDTH - HORIZONTAL_POSITION - 12
        setRedColor = setRedColor or false
        local _, wrappedLines = love.graphics.getFont():getWrap(stringToPrint, MAX_CREDIT_WIDTH)
        if (setRedColor) then
            love.graphics.setColor(255 / 255, 165 / 255, 0 / 255) -- orange
        end
        for _, line in ipairs(wrappedLines) do
            love.graphics.print(line, HORIZONTAL_POSITION, SCREEN_HIGH + offsetPrintCredits)
            offsetPrintCredits = offsetPrintCredits + OFF_SET_PRINT_CREDITS
        end
        if (setRedColor) then
            love.graphics.setColor(255, 255, 255, 255)            -- reset
        end
    end

    function self.creditsDraw()
        offsetPrintCredits = offsetPrintCreditsStart

        printNextCredit("********************************* CREDITS ***************************************", true)
        printNextCredit("************************ 'space' or Gamepad A to quit ***************************", true)
        printNextCredit("")

        printNextCredit("V nathanielthomasbrack-8-bit-loop-189494.mp3", true)
        printNextCredit("Sound Effect by Nathaniel Brack from Pixabay")
        printNextCredit("Sound Effect from https://pixabay.com/users/nathanielthomasbrack-42191861/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=189494")
        printNextCredit("Pixabay license: https://pixabay.com//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=189494")
        printNextCredit("")

        printNextCredit("V bombinsound-football-football-soccer-game-music-08-second-490554.mp3", true)
        printNextCredit("Sound Effect by Bomb Sound from Pixabay")
        printNextCredit("Sound Effect from https://pixabay.com/users/bombinsound-54782632/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=490554")
        printNextCredit("Pixabay license: https://pixabay.com//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=490554")
        printNextCredit("")

        printNextCredit("V Music For level 1", true)
        printNextCredit("Titre:  Starcade")
        printNextCredit("Auteur: Blue Navi")
        printNextCredit("Source: https://soundcloud.com/blue-navi")
        printNextCredit("Licence: https://creativecommons.org/licenses/by-sa/3.0/deed.fr")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For level 2", true)
        printNextCredit("Titre:  Reset")
        printNextCredit("Auteur: Jaunter")
        printNextCredit("Source: https://jaunter.bandcamp.com")
        printNextCredit("Licence: https://creativecommons.org/licenses/by/3.0/")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For level 3", true)
        printNextCredit("Titre:  Les Champs Etoilés")
        printNextCredit("Auteur: Karol Piczak")
        printNextCredit("Source: https://soundcloud.com/karol-piczak")
        printNextCredit("Licence: https://creativecommons.org/licenses/by/3.0/deed.fr")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For level 4", true)
        printNextCredit("Titre:  Cascade")
        printNextCredit("Auteur: Kubbi")
        printNextCredit("Source: http://www.kubbimusic.com/")
        printNextCredit("Licence: https://creativecommons.org/licenses/by-sa/3.0/deed.fr")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For level 5", true)
        printNextCredit("Titre:  I Can't Stop")
        printNextCredit("Auteur: Punch Deck")
        printNextCredit("Source: https://soundcloud.com/punch-deck")
        printNextCredit("Licence: https://creativecommons.org/licenses/by/4.0/deed.fr")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For level 6", true)
        printNextCredit("Titre:  Dystopia")
        printNextCredit("Auteur: Luke Hall")
        printNextCredit("Source: https://soundcloud.com/c_luke_hall")
        printNextCredit("Licence: https://creativecommons.org/licenses/by-sa/3.0/deed.fr")
        printNextCredit("Téléchargement: https://www.auboutdufil.com")
        printNextCredit("")

        printNextCredit("V Music For Credits", true)
        printNextCredit("retro-wave-style-track-59892.mp3")
        printNextCredit("Sound Effect from https://pixabay.com/sound-effects/retro-wave-style-track-59892/")
        printNextCredit("Pixabay license://pixabay.com/sound-effects/retro-wave-style-track-59892/")
        printNextCredit("")

        printNextCredit("V explosion_asteroid-101886.mp3", true)
        printNextCredit("Sound Effect from https://pixabay.com/sound-effects/explosion-asteroid-101886/")
        printNextCredit("Pixabay license://pixabay.com/sound-effects/retro-wave-style-track-59892/")
        printNextCredit("")

        printNextCredit("V 8-bit-cannon-fire-96505.mp3", true)
        printNextCredit("Sound Effect from https://pixabay.com/sound-effects/8-bit-cannon-fire-96505/")
        printNextCredit("Pixabay license://pixabay.com/sound-effects/retro-wave-style-track-59892/")
        printNextCredit("")

        printNextCredit("V hurt_c_08-102842.mp3", true)
        printNextCredit("Sound Effect from https://pixabay.com/sound-effects/hurt-c-08-102842/")
        printNextCredit("Pixabay license://pixabay.com/sound-effects/retro-wave-style-track-59892/")
        printNextCredit("")

        printNextCredit("V freesound_community-coin-upaif-14631.mp3", true)
        printNextCredit("Sound Effect by freesound_community")
        printNextCredit("https://pixabay.com/users/freesound_community-46691455/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=14631")
        printNextCredit("from Pixabay")
        printNextCredit("https://pixabay.com//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=14631")
        printNextCredit("")

        printNextCredit("V freesound_community-080205_life-lost-game-over-89697.mp3", true)
        printNextCredit("Sound Effect by freesound_community from Pixabay")
        printNextCredit("Sound Effect from https://pixabay.com/users/freesound_community-46691455/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=89697")
        printNextCredit("Pixabay license: https://pixabay.com/sound-effects//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=89697")
        printNextCredit("")

        printNextCredit("V tuomas_data-game-over-31-179699.mp3", true)
        printNextCredit("Sound Effect by Tuomas_Data from Pixabay")
        printNextCredit("Sound Effect from https://pixabay.com/users/tuomas_data-40753689/?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=179699")
        printNextCredit("Pixabay license: https://pixabay.com/sound-effects//?utm_source=link-attribution&utm_medium=referral&utm_campaign=music&utm_content=179699")
        printNextCredit("")

        printNextCredit("V BACKGROUNDS", true)
        printNextCredit("Backgrounds are coming from :")
        printNextCredit("https://screamingbrainstudios.itch.io/seamless-space-backgrounds")
        printNextCredit("")

        printNextCredit("V FONTS", true)
        printNextCredit("Heavy Data is developed by Vic Fieger")
        printNextCredit("  Licence : Vic Fieger License.")
        printNextCredit("VT323 is developed by Peter Hull")
        printNextCredit("  Licence : SIL Open Font License, Version 1.1 License.")

        offsetPrintCreditsEnd = offsetPrintCredits
    end

    function self.gameover()
        local HORIZONTAL_GOVER_POSITION = 0
        local VERTICAL_POSITION = 140
        local OFF_SET_PRINT_GAMEOVER = 10
        local offsetPrintGameOver = 0


        local loseGamePng = love.graphics.newImage("backgroud/lose512x512.png")
		love.graphics.draw(loseGamePng, 0, 0, 0)

        love.graphics.print("******************* GAMEOVER **************************", HORIZONTAL_GOVER_POSITION,
            VERTICAL_POSITION + offsetPrintGameOver)
        offsetPrintGameOver = offsetPrintGameOver + OFF_SET_PRINT_GAMEOVER
        love.graphics.print("*******************************************************", HORIZONTAL_GOVER_POSITION,
            VERTICAL_POSITION + offsetPrintGameOver)
        offsetPrintGameOver = offsetPrintGameOver + OFF_SET_PRINT_GAMEOVER
        love.graphics.print("*** Press 'space' or Gamepad (A) to restart and continue **", HORIZONTAL_GOVER_POSITION,
            VERTICAL_POSITION + offsetPrintGameOver)
        offsetPrintGameOver = offsetPrintGameOver + OFF_SET_PRINT_GAMEOVER
    end

    function self.gamepadShortcuts()
        local HORIZONTAL_SHORTCUT_POSITION = 20
        local VERTICAL_POSITION = SCREEN_HIGH - 150
        local OFF_SET_PRINT_SHORTCUTS = 10
        local OffsetPrintBonus = 0

        local loseGamePng = love.graphics.newImage("backgroud/pad.png")
		love.graphics.draw(loseGamePng, 0, 0, 0)

        local function printNextPadShortcut(stringToPrint)
            love.graphics.print(stringToPrint, HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
            OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        end

        printNextPadShortcut("********************************* Gamepad Shortcuts ****************************")
        printNextPadShortcut("LT : to decrease the speed of the ship        --- RT : to increase the speed of the ship")
        printNextPadShortcut("LB : to stop the ship                         --- RB : to stop the ship                 ")
        printNextPadShortcut("Left stick up    : N/A                        --- Y  : N/A")
        printNextPadShortcut("Left stick left  : N/A                        --- X  : N/A")
        printNextPadShortcut("Left stick right : N/A                        --- B  : to activate MEGA BOMB")
        printNextPadShortcut("Left stick down  : N/A                        --- A  : to fire")
        printNextPadShortcut("D-Pad up    : to increase the weapon (debug)  --- Right stick up    : N/A")
        printNextPadShortcut("D-Pad left  : select the left weapon (debug)  --- Right stick left  : N/A")
        printNextPadShortcut("D-Pad right : select the right weapon (debug) --- Right stick right : N/A")
        printNextPadShortcut("D-Pad down  : on/off debug mode               --- Right stick down  : N/A")
        printNextPadShortcut("Guide  : come back to menu                    --- Start : come back to menu")
        printNextPadShortcut("***************************  'space' or Gamepad (A) to quit  *******************")
    end

    function self.shortcutsAndBonus()
        local HORIZONTAL_SHORTCUT_POSITION = 50
        local VERTICAL_POSITION = 20
        local OFF_SET_PRINT_SHORTCUTS = 10
        local OffsetPrintBonus = 0
        local xBonusPosition = 0
        local yBonusPosition = 0

        love.graphics.print("************************ Keyboard Shortcuts And Bonus **************************",
            HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 3

        love.graphics.setColor(255 / 255, 165 / 255, 0 / 255) -- orange
        love.graphics.print("**** SHORTCUTS during the game *************", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        love.graphics.print("UP ARROW       to go forward", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("DOWN ARROW     to go backward", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("LEFT ARROW     to turn left", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("RIGHT ARROW    to turn right", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("SPACE          to fire", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("'s'            to stop the ship", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.print("'q'            to go back menu", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        love.graphics.setColor(255 / 255, 165 / 255, 0 / 255) -- orange
        love.graphics.print("**** SHORTCUTS if debug mode activated *****", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2
        love.graphics.print("'d'            to activate/desactivate debug game information", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("In red for BONUS, the key to press in debug mode to activate/desactivate the BONUS",
            HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 4

        love.graphics.setColor(255 / 255, 165 / 255, 0 / 255) -- orange
        love.graphics.print("**** BONUS 'w' and 'c' to select and 'x' to activate/desactivate *****", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255)            -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_triple_shoot.png")
        xBonusPosition = HORIZONTAL_SHORTCUT_POSITION
        HORIZONTAL_SHORTCUT_POSITION = HORIZONTAL_SHORTCUT_POSITION + 25
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Side fire activated FIRST, main fire put back in SECOND", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_increase_shoot.png")
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Missile size can be increased TWICE", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_machine_gun_shoot.png")
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Rate of fire can be increased TWICE", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_vise.png")
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Laser sight", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_sinus_shoot.png")
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Shot with sinusoidal trajectory", HORIZONTAL_SHORTCUT_POSITION, VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 2

        BonusPng = love.graphics.newImage("sprites/bonus_bouclier.png")
        yBonusPosition = VERTICAL_POSITION + OffsetPrintBonus
        love.graphics.draw(BonusPng, xBonusPosition, yBonusPosition, 0, 1 / 3, 1 / 3)
        love.graphics.print("Shield protection for limited time", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS
        love.graphics.setColor(255, 0, 0) -- red
        love.graphics.print("    to activate/desactivate in debug mode", HORIZONTAL_SHORTCUT_POSITION,
            VERTICAL_POSITION + OffsetPrintBonus)
        love.graphics.setColor(255, 255, 255, 255) -- reset
        OffsetPrintBonus = OffsetPrintBonus + OFF_SET_PRINT_SHORTCUTS * 3

        love.graphics.print("***************************  'space' or Gamepad (A) to quit  *************************",
            HORIZONTAL_SHORTCUT_POSITION - 25, VERTICAL_POSITION + OffsetPrintBonus)
    end

    function self.congratulation()
        local HORIZONTAL_CONGRAT_POSITION = 50
        local VERTICAL_POSITION = 90
        local OFF_SET_PRINT_CONGRAT = 10
        local offsetPrintWin = 0

        local winGamePng = love.graphics.newImage("backgroud/512x512_win.png")
		love.graphics.draw(winGamePng, 0, 0, 0)

        love.graphics.print("******************************************* CONGRATULATION **************************",
            HORIZONTAL_CONGRAT_POSITION, VERTICAL_POSITION + offsetPrintWin)
        offsetPrintWin = offsetPrintWin + OFF_SET_PRINT_CONGRAT
        love.graphics.print(
            "*********************************** You succeed to finish this small game   ***********************",
            HORIZONTAL_CONGRAT_POSITION, VERTICAL_POSITION + offsetPrintWin)
        offsetPrintWin = offsetPrintWin + OFF_SET_PRINT_CONGRAT
        love.graphics.print("************************ Press 'space' or Gamepad (A) to restart and continue *****", HORIZONTAL_CONGRAT_POSITION,
            VERTICAL_POSITION + offsetPrintWin)
        offsetPrintWin = offsetPrintWin + OFF_SET_PRINT_CONGRAT
    end

    return self
end
