local STATE = {
    MENU = "menu",
    PLAYING = "playing",
    ENTERING_CAVE = "entering_cave",
    FADING_OUT = "fading_out",
    INSIDE_CAVE = "inside_cave",
    FADING_IN = "fading_in",
}

local is_mobile = (love.system.getOS() == "Android" or love.system.getOS() == "iOS")

local menu_img, map_img
local down_imgs, up_imgs, left_imgs, right_imgs
local menu_music
local game_music

local position = { x = 0, y = 0 }
local scale = 3.0
local current_frame = 0
local frame_timer = 0.0
local frame_speed = 0.15
local direction = 0

local cave_point = { x = 964.0, y = 334.0 }

local state = STATE.MENU
local fade_alpha = 0.0
local enter_timer = 0.0
local can_enter_cave = true
local player_alpha = 1.0

local is_debug_mode = false
local menu_text_pos = { x = 945.0, y = 787.0 }

local camera = { x = 0, y = 0, zoom = 1.0 }

local touch_buttons = {}
local menu_button = {}
local button_size = 100
local button_margin = 30
local active_button = nil
local menu_btn_pressed = false

local function init_buttons()
    local sw, sh = love.graphics.getDimensions()

    local cx = button_margin + button_size * 1.5
    local cy = sh - button_margin - button_size * 1.5

    touch_buttons = {
        up = { x = cx, y = cy - button_size - 10, w = button_size, h = button_size },
        down = { x = cx, y = cy + button_size + 10, w = button_size, h = button_size },
        left = { x = cx - button_size - 10, y = cy, w = button_size, h = button_size },
        right = { x = cx + button_size + 10, y = cy, w = button_size, h = button_size },
    }

    local btn_w, btn_h = 220, 70

    menu_button = {
        x = (sw - btn_w) / 2,
        y = sh - btn_h - 80,
        w = btn_w,
        h = btn_h,
    }
end

local function point_in_rect(px, py, rect)
    return px >= rect.x and px <= rect.x + rect.w and
           py >= rect.y and py <= rect.y + rect.h
end

local function find_button(px, py)
    for name, rect in pairs(touch_buttons) do
        if point_in_rect(px, py, rect) then
            return name
        end
    end
    return nil
end

local function start_game()
    if state ~= STATE.MENU then return end

    if menu_music and menu_music:isPlaying() then
        menu_music:stop()
    end

    if game_music then
        game_music:play()
    end

    menu_btn_pressed = false
    state = STATE.PLAYING
end

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")

    menu_img = love.graphics.newImage("res/menu.png")
    map_img = love.graphics.newImage("res/map.png")

    love.window.setMode(menu_img:getWidth(), menu_img:getHeight(), {
        resizable = true
    })

    down_imgs = {
        love.graphics.newImage("res/down.png"),
        love.graphics.newImage("res/down2.png"),
        love.graphics.newImage("res/down3.png"),
    }

    up_imgs = {
        love.graphics.newImage("res/up.png"),
        love.graphics.newImage("res/up2.png"),
        love.graphics.newImage("res/up3.png"),
    }

    left_imgs = {
        love.graphics.newImage("res/left.png"),
        love.graphics.newImage("res/left2.png"),
    }

    right_imgs = {
        love.graphics.newImage("res/right.png"),
        love.graphics.newImage("res/right2.png"),
    }

    menu_music = love.audio.newSource("res/menu.mp3", "stream")
    menu_music:setLooping(true)
    menu_music:setVolume(1.0)
    menu_music:play()

    game_music = love.audio.newSource("res/game.mp3", "stream")
    game_music:setLooping(true)
    game_music:setVolume(1.0)

    position.x = map_img:getWidth() / 2.0
    position.y = map_img:getHeight() / 2.0

    love.graphics.setFont(love.graphics.newFont(20))

    init_buttons()
end

function love.mousepressed(x, y, button)
    if button ~= 1 then return end

    if state == STATE.MENU then
        if is_mobile and point_in_rect(x, y, menu_button) then
            menu_btn_pressed = true
            start_game()
        end
        return
    end

    if state ~= STATE.PLAYING and state ~= STATE.ENTERING_CAVE then return end

    if is_mobile then
        active_button = find_button(x, y)
    end
end

function love.mousereleased(x, y, button)
    if button ~= 1 then return end

    active_button = nil
    menu_btn_pressed = false
end

function love.touchpressed(id, x, y)
    local px, py = x, y

    if px < 1 and py < 1 then
        px = px * love.graphics.getWidth()
        py = py * love.graphics.getHeight()
    end

    if state == STATE.MENU then
        if point_in_rect(px, py, menu_button) then
            menu_btn_pressed = true
            start_game()
        end
        return
    end

    if state ~= STATE.PLAYING and state ~= STATE.ENTERING_CAVE then return end

    active_button = find_button(px, py)
end

function love.touchreleased(id, x, y)
    active_button = nil
    menu_btn_pressed = false
end

function love.keypressed(key)
    if key == "f" then
        love.window.setFullscreen(not love.window.getFullscreen())
    end

    if key == "n" and state ~= STATE.MENU then
        is_debug_mode = not is_debug_mode
    end

    if state == STATE.MENU then
        if key == "return" or key == "enter" then
            start_game()
        end

    elseif state == STATE.INSIDE_CAVE then
        if key == "space" or key == "return" or key == "enter" then
            fade_alpha = 1.0
            state = STATE.FADING_IN
        end
    end
end

function love.update(dt)
    local is_moving = false

    if state == STATE.PLAYING then
        player_alpha = 1.0

        local dx, dy = 0, 0

        if is_mobile and active_button then
            if active_button == "up" then
                dy = -1
                direction = 1
            elseif active_button == "down" then
                dy = 1
                direction = 0
            elseif active_button == "left" then
                dx = -1
                direction = 2
            elseif active_button == "right" then
                dx = 1
                direction = 3
            end
        end

        if dx ~= 0 or dy ~= 0 then
            position.x = position.x + dx * 150.0 * dt
            position.y = position.y + dy * 150.0 * dt
            is_moving = true
        else
            if love.keyboard.isDown("right") then
                position.x = position.x + 150.0 * dt
                direction = 3
                is_moving = true
            end

            if love.keyboard.isDown("left") then
                position.x = position.x - 150.0 * dt
                direction = 2
                is_moving = true
            end

            if love.keyboard.isDown("up") then
                position.y = position.y - 150.0 * dt
                direction = 1
                is_moving = true
            end

            if love.keyboard.isDown("down") then
                position.y = position.y + 150.0 * dt
                direction = 0
                is_moving = true
            end
        end

        local dist_x = math.abs(position.x - cave_point.x)
        local dist_y = math.abs(position.y - cave_point.y)

        if dist_x < 15.0 and dist_y < 15.0 and can_enter_cave then
            state = STATE.ENTERING_CAVE
            direction = 1
            enter_timer = 0.0
            can_enter_cave = false
        end

        if dist_x > 40.0 or dist_y > 40.0 then
            can_enter_cave = true
        end

    elseif state == STATE.ENTERING_CAVE then
        enter_timer = enter_timer + dt
        direction = 1

        if position.y > cave_point.y - 15.0 then
            position.y = position.y - 20.0 * dt
        end

        if enter_timer > 0.5 then
            player_alpha = player_alpha - dt * 3.0

            if player_alpha < 0.0 then
                player_alpha = 0.0
            end
        end

        if enter_timer > 1.0 then
            state = STATE.FADING_OUT
        end

    elseif state == STATE.FADING_OUT then
        fade_alpha = fade_alpha + dt * 2.0

        if fade_alpha >= 1.0 then
            fade_alpha = 1.0
            state = STATE.INSIDE_CAVE
        end

    elseif state == STATE.FADING_IN then
        fade_alpha = fade_alpha - dt * 2.0

        if fade_alpha <= 0.0 then
            fade_alpha = 0.0
            position.x = cave_point.x
            position.y = cave_point.y
            direction = 0
            player_alpha = 1.0
            state = STATE.PLAYING
        end
    end

    if state == STATE.PLAYING then
        if is_moving then
            frame_timer = frame_timer + dt

            if frame_timer >= frame_speed then
                frame_timer = 0.0
                current_frame = current_frame + 1
            end
        else
            current_frame = 0
        end
    end

    update_camera()
end

function update_camera()
    local sw, sh = love.graphics.getDimensions()
    local mw, mh = map_img:getWidth(), map_img:getHeight()

    local scale_x = sw / mw
    local scale_y = sh / mh

    camera.zoom = math.max(scale_x, scale_y)

    local half_w = (sw / 2.0) / camera.zoom
    local half_h = (sh / 2.0) / camera.zoom

    camera.x = position.x
    camera.y = position.y

    if camera.x - half_w < 0 then
        camera.x = half_w
    end

    if camera.x + half_w > mw then
        camera.x = mw - half_w
    end

    if camera.y - half_h < 0 then
        camera.y = half_h
    end

    if camera.y + half_h > mh then
        camera.y = mh - half_h
    end
end

function love.draw()
    love.graphics.clear(0, 0, 0, 1)

    if state == STATE.MENU then
        local sw, sh = love.graphics.getDimensions()

        love.graphics.setColor(1, 1, 1, 1)

        love.graphics.draw(
            menu_img,
            0, 0, 0,
            sw / menu_img:getWidth(),
            sh / menu_img:getHeight()
        )

        if not is_mobile then
            love.graphics.setColor(0, 0, 0, 1)
            love.graphics.print("New game", menu_text_pos.x, menu_text_pos.y)
        end

        if is_mobile then
            if menu_btn_pressed then
                love.graphics.setColor(1, 0.8, 0, 1)
            else
                love.graphics.setColor(0.3, 0.3, 0.3, 1)
            end

            love.graphics.rectangle(
                "fill",
                menu_button.x,
                menu_button.y,
                menu_button.w,
                menu_button.h
            )

            love.graphics.setColor(1, 1, 1, 1)

            love.graphics.rectangle(
                "line",
                menu_button.x,
                menu_button.y,
                menu_button.w,
                menu_button.h
            )

            local text = "New Game"
            local font = love.graphics.getFont()

            local tw = font:getWidth(text)
            local th = font:getHeight()

            love.graphics.print(
                text,
                menu_button.x + (menu_button.w - tw) / 2,
                menu_button.y + (menu_button.h - th) / 2
            )
        end

        love.graphics.setColor(1, 1, 1, 1)
        return
    end

    local sw, sh = love.graphics.getDimensions()

    love.graphics.push()

    love.graphics.translate(sw / 2.0, sh / 2.0)
    love.graphics.scale(camera.zoom)
    love.graphics.translate(-camera.x, -camera.y)

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(map_img, 0, 0)

    if state ~= STATE.INSIDE_CAVE and player_alpha > 0.0 then
        local tex

        if direction == 0 then
            tex = down_imgs[(current_frame % 3) + 1]
        elseif direction == 1 then
            tex = up_imgs[(current_frame % 3) + 1]
        elseif direction == 2 then
            tex = left_imgs[(current_frame % 2) + 1]
        else
            tex = right_imgs[(current_frame % 2) + 1]
        end

        love.graphics.setColor(1, 1, 1, player_alpha)
        love.graphics.draw(tex, position.x, position.y, 0, scale, scale)
    end

    love.graphics.pop()

    if fade_alpha > 0.0 then
        love.graphics.setColor(0, 0, 0, fade_alpha)
        love.graphics.rectangle("fill", 0, 0, sw, sh)
    end

    if is_mobile and (state == STATE.PLAYING or state == STATE.ENTERING_CAVE) then
        for name, btn in pairs(touch_buttons) do
            if active_button == name then
                love.graphics.setColor(1, 0.8, 0, 1)
            else
                love.graphics.setColor(0.3, 0.3, 0.3, 1)
            end

            love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h)

            love.graphics.setColor(1, 1, 1, 1)

            love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h)

            local cxp = btn.x + btn.w / 2
            local cyp = btn.y + btn.h / 2
            local r = 20

            if name == "up" then
                love.graphics.polygon("fill",
                    cxp, cyp - r,
                    cxp - r, cyp + r,
                    cxp + r, cyp + r
                )
            elseif name == "down" then
                love.graphics.polygon("fill",
                    cxp, cyp + r,
                    cxp - r, cyp - r,
                    cxp + r, cyp - r
                )
            elseif name == "left" then
                love.graphics.polygon("fill",
                    cxp - r, cyp,
                    cxp + r, cyp - r,
                    cxp + r, cyp + r
                )
            elseif name == "right" then
                love.graphics.polygon("fill",
                    cxp + r, cyp,
                    cxp - r, cyp - r,
                    cxp - r, cyp + r
                )
            end
        end

        love.graphics.setColor(1, 1, 1, 1)
    end

    love.graphics.setColor(1, 0, 0, 1)

    love.graphics.print(
        string.format("Player X: %.2f", position.x),
        10, 10
    )

    love.graphics.print(
        string.format("Player Y: %.2f", position.y),
        10, 35
    )

    if state == STATE.INSIDE_CAVE then
        love.graphics.setColor(0, 1, 0, 1)
        love.graphics.print("You are inside the cave!", 10, 60)

        love.graphics.setColor(1, 1, 0, 1)
        love.graphics.print("Press SPACE to leave", 10, 85)
    end

    if is_debug_mode and state ~= STATE.MENU then
        local mx, my = love.mouse.getPosition()

        love.graphics.setColor(1, 0, 0, 1)
        love.graphics.circle("fill", mx, my, 5)

        love.graphics.setColor(0, 1, 0, 1)

        love.graphics.print(
            string.format("Mouse: %d, %d", mx, my),
            10, sh - 30
        )

        love.graphics.print("DEBUG MODE (N)", 10, sh - 60)
    end

    love.graphics.setColor(1, 1, 1, 1)
end