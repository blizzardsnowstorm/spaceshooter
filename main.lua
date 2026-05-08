local ship = {}
local planet = {}
local camX, camY = 0, 0
local exhaust1, exhaust2, exp1, exp2, exp3, legsOn, legsOff, bulletImg, drill1
local enemyImg, enemyBulletImg
local bullets = {}
local enemyBullets = {}
local enemies = {}
local timer = 0
local explodeTimer = 0
local gravity = 150
local isGameOver = false
local crashX, crashY = 0, 0
local legsDeployed = false

-- Minimap Config
local minimap = { x = 640, y = 10, w = 150, h = 150, scale = 0.05 }

function love.load()
    ship.img = love.graphics.newImage("ship.png")
    exhaust1 = love.graphics.newImage("exhaust.png")
    exhaust2 = love.graphics.newImage("exhaust2.png")
    exp1 = love.graphics.newImage("explosion.png")
    exp2 = love.graphics.newImage("explosion2.png")
    exp3 = love.graphics.newImage("explosion3.png")
    legsOn = love.graphics.newImage("deployedlegs.png")
    legsOff = love.graphics.newImage("undeployedlegs.png")
    bulletImg = love.graphics.newImage("bullet1.png")
    enemyImg = love.graphics.newImage("enemy1.png")
    enemyBulletImg = love.graphics.newImage("bullet1.png")
    drill1 = love.graphics.newImage("drill1.png")

    ship.x = love.graphics.getWidth() / 2
    ship.y = love.graphics.getHeight() - 136
    ship.angle = -math.pi / 2
    ship.vx, ship.vy = 0, 0
    ship.thrust = 300
    ship.safeSpeed = 250

    planet.x, planet.y = love.graphics.getWidth() / 2, 1000
    planet.radius = 800
    camX, camY = 0, 286
    bullets, enemyBullets, enemies = {}, {}, {}
    explodeTimer = 0

    table.insert(enemies, {x = 200, y = 200, shootTimer = 0, hoverSeed = math.random() * 10, alive = true, explodeTimer = 0})
end

function love.keypressed(key)
    if not isGameOver then
        if key == "f" then legsDeployed = not legsDeployed end
        if key == "space" then
            table.insert(bullets, {x = ship.x, y = ship.y, angle = ship.angle, speed = 600})
        end
    elseif key == "r" then
        isGameOver = false
        love.load()
    end
end

function love.update(dt)
    if isGameOver then explodeTimer = explodeTimer + dt return end
    timer = timer + dt

    local dx, dy = (planet.x + camX) - ship.x, (planet.y + camY) - ship.y
    local dist = math.sqrt(dx*dx + dy*dy)
    ship.vx = ship.vx + (dx / dist) * gravity * dt
    ship.vy = ship.vy + (dy / dist) * gravity * dt

    if love.keyboard.isDown("a") then ship.angle = ship.angle - 3 * dt end
    if love.keyboard.isDown("d") then ship.angle = ship.angle + 3 * dt end
    if love.keyboard.isDown("w") then
        ship.vx = ship.vx + math.cos(ship.angle) * ship.thrust * dt
        ship.vy = ship.vy + math.sin(ship.angle) * ship.thrust * dt
    end

    -- Enemy Logic
    for i = #enemies, 1, -1 do
        local e = enemies[i]
        if e.alive then
            local ex, ey = e.x + camX, e.y + camY
            local angleToPlayer = math.atan2(ship.y - ey, ship.x - ex)
            local distToPlayer = math.sqrt((ship.x - ex)^2 + (ship.y - ey)^2)
            
            -- Enemy Planet Collision / Repulsion
            local edx, edy = (planet.x + camX) - ex, (planet.y + camY) - ey
            local eDistToPlanet = math.sqrt(edx*edx + edy*edy)
            local buffer = 40 -- Minimum distance from planet surface
            
            if eDistToPlanet < planet.radius + buffer then
                -- Push the enemy away from the planet center
                e.x = e.x - (edx / eDistToPlanet) * 200 * dt
                e.y = e.y - (edy / eDistToPlanet) * 200 * dt
            end

            -- Normal Hover Movement
            if distToPlayer > 300 then
                e.x = e.x + math.cos(angleToPlayer) * 100 * dt
                e.y = e.y + math.sin(angleToPlayer) * 100 * dt
            elseif distToPlayer < 250 then
                e.x = e.x - math.cos(angleToPlayer) * 100 * dt
                e.y = e.y - math.sin(angleToPlayer) * 100 * dt
            end
            e.x = e.x + math.sin(timer + e.hoverSeed) * 50 * dt
            e.y = e.y + math.cos(timer + e.hoverSeed) * 50 * dt

            -- Enemy Shoot (Only if above ground)
            if eDistToPlanet > planet.radius then
                e.shootTimer = e.shootTimer + dt
                if e.shootTimer > 1.5 then
                    table.insert(enemyBullets, {x = ex, y = ey, angle = angleToPlayer, speed = 300})
                    e.shootTimer = 0
                end
            end
        else
            e.explodeTimer = e.explodeTimer + dt
            if e.explodeTimer > 0.75 then table.remove(enemies, i) end
        end
    end

    -- Bullet Collision
    for i = #bullets, 1, -1 do
        local b = bullets[i]
        b.x, b.y = b.x + math.cos(b.angle) * b.speed * dt - (ship.vx * dt), b.y + math.sin(b.angle) * b.speed * dt - (ship.vy * dt)
        for _, e in ipairs(enemies) do
            if e.alive then
                local ex, ey = e.x + camX, e.y + camY
                if math.sqrt((b.x - ex)^2 + (b.y - ey)^2) < 30 then
                    e.alive = false
                    table.remove(bullets, i)
                    break
                end
            end
        end
        if b.x < 0 or b.x > 800 or b.y < 0 or b.y > 600 then table.remove(bullets, i) end
    end

    -- Enemy Bullets
    for i = #enemyBullets, 1, -1 do
        local eb = enemyBullets[i]
        eb.x, eb.y = eb.x + math.cos(eb.angle) * eb.speed * dt - (ship.vx * dt), eb.y + math.sin(eb.angle) * eb.speed * dt - (ship.vy * dt)
        if math.sqrt((eb.x - ship.x)^2 + (eb.y - ship.y)^2) < 20 then isGameOver = true crashX, crashY = ship.x, ship.y end
        if eb.x < 0 or eb.x > 800 or eb.y < 0 or eb.y > 600 then table.remove(enemyBullets, i) end
    end

    -- Planet Collision (Player)
    if dist < planet.radius then
        local speed = math.sqrt(ship.vx*ship.vx + ship.vy*ship.vy)
        local threshold = legsDeployed and ship.safeSpeed or (ship.safeSpeed / 2)
        if speed > threshold then isGameOver = true crashX, crashY = ship.x, ship.y
        else
            ship.vx, ship.vy = -ship.vx * 0.5, -ship.vy * 0.5
            camX, camY = camX + (dx / dist) * (planet.radius - dist), camY + (dy / dist) * (planet.radius - dist)
        end
    end
    camX, camY = camX - ship.vx * dt, camY - ship.vy * dt
end

function love.draw()
    -- Stars
    for i = 1, 50 do
        love.graphics.setColor(1, 1, 1, 0.5)
        love.graphics.points((i * 100 + camX * 0.1) % 800, (i * 150 + camY * 0.1) % 600)
    end
    -- Planet
    love.graphics.setColor(0.2, 0.5, 0.2)
    love.graphics.circle("fill", planet.x + camX, planet.y + camY, planet.radius)
    love.graphics.setColor(0.4, 0.6, 1)
    love.graphics.circle("line", planet.x + camX, planet.y + camY, planet.radius)
    love.graphics.setColor(1, 1, 1)

    -- Enemies
    for _, e in ipairs(enemies) do
        local ex, ey = e.x + camX, e.y + camY
        if e.alive then
            love.graphics.draw(enemyImg, ex, ey, 0, 1, 1, enemyImg:getWidth()/2, enemyImg:getHeight()/2)
        else
            local curExp
            if e.explodeTimer < 0.25 then curExp = exp1 elseif e.explodeTimer < 0.5 then curExp = exp2 elseif e.explodeTimer < 0.75 then curExp = exp3 end
            if curExp then love.graphics.draw(curExp, ex, ey, 0, 1, 1, curExp:getWidth()/2, curExp:getHeight()/2) end
        end
    end

    -- Bullets
    for _, b in ipairs(bullets) do love.graphics.draw(bulletImg, b.x, b.y, b.angle + math.pi/2, 1, 1, bulletImg:getWidth()/2, bulletImg:getHeight()/2) end
    for _, eb in ipairs(enemyBullets) do love.graphics.draw(enemyBulletImg, eb.x, eb.y, eb.angle + math.pi/2, 1, 1, enemyBulletImg:getWidth()/2, enemyBulletImg:getHeight()/2) end

    -- Ship
    if not isGameOver then
        local da = ship.angle + math.pi/2
        if love.keyboard.isDown("w") then
            local ex = (math.floor(timer * 10) % 2 == 0) and exhaust2 or exhaust1
            love.graphics.draw(ex, ship.x, ship.y, da, 1, 1, ex:getWidth()/2, ex:getHeight()/2)
        end
        local lg = legsDeployed and legsOn or legsOff
        love.graphics.draw(lg, ship.x, ship.y, da, 1, 1, lg:getWidth()/2, lg:getHeight()/2)
        love.graphics.draw(ship.img, ship.x, ship.y, da, 1, 1, ship.img:getWidth()/2, ship.img:getHeight()/2)
    else
        local curExp
        if explodeTimer < 0.25 then curExp = exp1 elseif explodeTimer < 0.5 then curExp = exp2 elseif explodeTimer < 0.75 then curExp = exp3 end
        if curExp then love.graphics.draw(curExp, crashX, crashY, 0, 1, 1, curExp:getWidth()/2, curExp:getHeight()/2) end
        love.graphics.print("CRASHED! Press 'R' to Restart", 10, 10)
    end

    -- MINIMAP DRAWING
    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", minimap.x, minimap.y, minimap.w, minimap.h)
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.rectangle("line", minimap.x, minimap.y, minimap.w, minimap.h)

    love.graphics.setScissor(minimap.x, minimap.y, minimap.w, minimap.h)
    love.graphics.setColor(1, 1, 1, 1)

    -- Planet on map
    local mapPlanetX = minimap.x + minimap.w/2 + (planet.x + camX - ship.x) * minimap.scale
    local mapPlanetY = minimap.y + minimap.h/2 + (planet.y + camY - ship.y) * minimap.scale
    love.graphics.setColor(0.2, 0.5, 0.2)
    love.graphics.circle("fill", mapPlanetX, mapPlanetY, planet.radius * minimap.scale)

    -- Enemies on map
    love.graphics.setColor(1, 1, 1)
    for _, e in ipairs(enemies) do
        if e.alive then
            local mex = minimap.x + minimap.w/2 + (e.x + camX - ship.x) * minimap.scale
            local mey = minimap.y + minimap.h/2 + (e.y + camY - ship.y) * minimap.scale
            love.graphics.draw(enemyImg, mex, mey, 0, 0.1, 0.1, enemyImg:getWidth()/2, enemyImg:getHeight()/2)
        end
    end

    -- Ship on map
    love.graphics.draw(ship.img, minimap.x + minimap.w/2, minimap.y + minimap.h/2, ship.angle + math.pi/2, 0.1, 0.1, ship.img:getWidth()/2, ship.img:getHeight()/2)

    love.graphics.setScissor()
end
