--[[
    MODERN HERO HUB
    LocalScript untuk game yang memiliki struktur module/remote seperti script sumber.
    Pasang sebagai LocalScript di StarterPlayerScripts atau jalankan di client yang mendukung
    akses ke module UI game. Tombol menjalankan setiap fitur satu kali.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--============================================================
-- CONFIG
--============================================================

local CONFIG = {
    RequestDelay = 0.45,
    GearDelay = 0.5,
    Theme = {
        Background = Color3.fromRGB(14, 17, 25),
        Panel = Color3.fromRGB(22, 27, 39),
        Panel2 = Color3.fromRGB(29, 36, 51),
        Accent = Color3.fromRGB(111, 92, 255),
        Accent2 = Color3.fromRGB(65, 190, 170),
        Text = Color3.fromRGB(239, 242, 250),
        Muted = Color3.fromRGB(145, 155, 175),
        Good = Color3.fromRGB(73, 205, 143),
        Warn = Color3.fromRGB(255, 190, 80),
        Bad = Color3.fromRGB(255, 100, 115),
    }
}

local RS = ReplicatedStorage
local UI = require(RS:WaitForChild("Client"):WaitForChild("UI"))
local Defs = require(RS:WaitForChild("Shared"):WaitForChild("Defs"))
local Meta = require(RS:WaitForChild("Shared"):WaitForChild("Meta"))

local Remotes = RS:WaitForChild("Remotes")
local GearRemote = Remotes:WaitForChild("Gear")
local LevelRemote = Remotes:WaitForChild("Level")
local EvolveRemote = Remotes:WaitForChild("Evolve")

local running = {}
local logLines = {}
local selectedTab = "Dashboard"

--============================================================
-- DATA ACCESS
--============================================================

local function GetUpvalues(fn)
    if type(fn) ~= "function" then return nil end
    local getter = (debug and debug.getupvalues) or getupvalues
    if type(getter) ~= "function" then return nil end
    local ok, values = pcall(getter, fn)
    if ok and type(values) == "table" then return values end
    return nil
end

local function GetData(predicate)
    predicate = predicate or function(value)
        return type(value) == "table"
    end

    if type(UI.Data) == "function" then
        local ok, value = pcall(function()
            return UI.Data()
        end)
        if ok and predicate(value) then return value end
    end

    local values = GetUpvalues(UI.OnData)
    if values then
        for _, value in pairs(values) do
            if predicate(value) then return value end
        end
    end
    return nil
end

local function GetOwnedData()
    return GetData(function(d)
        return type(d) == "table" and type(d.owned) == "table"
    end)
end

local function GetGearData()
    return GetData(function(d)
        return type(d) == "table"
            and type(d.team) == "table"
            and type(d.gear) == "table"
            and type(d.equip) == "table"
    end)
end

--============================================================
-- UI HELPERS
--============================================================

local old = PlayerGui:FindFirstChild("ModernHeroHub")
if old then old:Destroy() end

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, parent)
end

local function stroke(parent, color, transparency)
    make("UIStroke", {
        Color = color or CONFIG.Theme.Panel2,
        Transparency = transparency or 0,
        Thickness = 1
    }, parent)
end

local function padding(parent, amount)
    make("UIPadding", {
        PaddingTop = UDim.new(0, amount),
        PaddingBottom = UDim.new(0, amount),
        PaddingLeft = UDim.new(0, amount),
        PaddingRight = UDim.new(0, amount)
    }, parent)
end

local Gui = make("ScreenGui", {
    Name = "ModernHeroHub",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, PlayerGui)

local Main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(680, 490),
    Position = UDim2.new(0.5, -340, 0.5, -245),
    BackgroundColor3 = CONFIG.Theme.Background,
    BorderSizePixel = 0
}, Gui)
corner(Main, 16)
stroke(Main, Color3.fromRGB(68, 76, 105), 0.25)

local Scale = make("UIScale", {Scale = 1}, Main)
local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    Scale.Scale = math.clamp(math.min(viewport.X / 760, viewport.Y / 570), 0.65, 1)
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local Header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundColor3 = CONFIG.Theme.Panel,
    BorderSizePixel = 0
}, Main)
corner(Header, 16)

make("Frame", {
    Position = UDim2.new(0, 0, 1, -16),
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundColor3 = CONFIG.Theme.Panel,
    BorderSizePixel = 0
}, Header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 9),
    Size = UDim2.new(1, -90, 0, 25),
    Font = Enum.Font.GothamBold,
    Text = "HERO HUB",
    TextSize = 19,
    TextColor3 = CONFIG.Theme.Text,
    TextXAlignment = Enum.TextXAlignment.Left
}, Header)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(21, 34),
    Size = UDim2.new(1, -100, 0, 16),
    Font = Enum.Font.Gotham,
    Text = "Automation dashboard  •  Client",
    TextSize = 10,
    TextColor3 = CONFIG.Theme.Muted,
    TextXAlignment = Enum.TextXAlignment.Left
}, Header)

local Close = make("TextButton", {
    Size = UDim2.fromOffset(34, 34),
    Position = UDim2.new(1, -47, 0, 14),
    BackgroundColor3 = Color3.fromRGB(55, 42, 58),
    Text = "×",
    TextSize = 23,
    Font = Enum.Font.Gotham,
    TextColor3 = CONFIG.Theme.Text,
    AutoButtonColor = true
}, Header)
corner(Close, 9)
Close.MouseButton1Click:Connect(function() Gui:Destroy() end)

-- Drag window
do
    local dragging, dragStart, startPos
    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = Main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

local Sidebar = make("Frame", {
    Position = UDim2.fromOffset(14, 76),
    Size = UDim2.new(0, 145, 1, -90),
    BackgroundColor3 = CONFIG.Theme.Panel,
    BorderSizePixel = 0
}, Main)
corner(Sidebar, 12)
padding(Sidebar, 9)
make("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Sidebar)

local Content = make("Frame", {
    Position = UDim2.fromOffset(172, 76),
    Size = UDim2.new(1, -186, 1, -90),
    BackgroundTransparency = 1
}, Main)

local PageTitle = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 30),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Dashboard",
    TextSize = 18,
    TextColor3 = CONFIG.Theme.Text,
    TextXAlignment = Enum.TextXAlignment.Left
}, Content)

local PageSubtitle = make("TextLabel", {
    Position = UDim2.fromOffset(0, 29),
    Size = UDim2.new(1, 0, 0, 20),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Jalankan fitur otomatis dari panel ini.",
    TextSize = 11,
    TextColor3 = CONFIG.Theme.Muted,
    TextXAlignment = Enum.TextXAlignment.Left
}, Content)

local Page = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 57),
    Size = UDim2.new(1, 0, 1, -57),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = CONFIG.Theme.Accent,
    CanvasSize = UDim2.new()
}, Content)
local PageLayout = make("UIListLayout", {
    Padding = UDim.new(0, 10),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Page)
PageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    Page.CanvasSize = UDim2.fromOffset(0, PageLayout.AbsoluteContentSize.Y + 8)
end)

local function clearPage()
    for _, child in ipairs(Page:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end
end

local function addSection(title, description)
    local card = make("Frame", {
        Size = UDim2.new(1, -5, 0, 57),
        BackgroundColor3 = CONFIG.Theme.Panel,
        BorderSizePixel = 0
    }, Page)
    corner(card, 10)
    padding(card, 11)
    make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 19),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = title,
        TextSize = 12,
        TextColor3 = CONFIG.Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)
    make("TextLabel", {
        Position = UDim2.fromOffset(0, 22),
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = description or "",
        TextSize = 10,
        TextColor3 = CONFIG.Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)
    return card
end

local function addAction(title, description, callback, accent)
    local card = make("Frame", {
        Size = UDim2.new(1, -5, 0, 76),
        BackgroundColor3 = CONFIG.Theme.Panel,
        BorderSizePixel = 0
    }, Page)
    corner(card, 11)
    stroke(card, CONFIG.Theme.Panel2, 0.2)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -145, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = title,
        TextSize = 12,
        TextColor3 = CONFIG.Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 33),
        Size = UDim2.new(1, -145, 0, 30),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = description,
        TextSize = 10,
        TextWrapped = true,
        TextColor3 = CONFIG.Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top
    }, card)

    local button = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(112, 34),
        BackgroundColor3 = accent or CONFIG.Theme.Accent,
        Text = "RUN",
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextColor3 = Color3.new(1, 1, 1),
        AutoButtonColor = true
    }, card)
    corner(button, 8)

    button.MouseButton1Click:Connect(function()
        if running[title] then
            log("Sedang berjalan: " .. title, "warn")
            return
        end
        running[title] = true
        button.Text = "RUNNING..."
        button.BackgroundColor3 = CONFIG.Theme.Warn
        task.spawn(function()
            local ok, err = xpcall(callback, debug.traceback)
            if not ok then
                log(title .. " error: " .. tostring(err), "bad")
            else
                log(title .. " selesai.", "good")
            end
            running[title] = nil
            if button.Parent then
                button.Text = "RUN"
                button.BackgroundColor3 = accent or CONFIG.Theme.Accent
            end
        end)
    end)
end

local LogLabel
local function log(message, kind)
    local prefix = os.date("%H:%M:%S")
    table.insert(logLines, 1, {
        text = "[" .. prefix .. "] " .. tostring(message),
        color = kind == "bad" and CONFIG.Theme.Bad
            or kind == "good" and CONFIG.Theme.Good
            or kind == "warn" and CONFIG.Theme.Warn
            or CONFIG.Theme.Muted
    })
    while #logLines > 70 do table.remove(logLines) end
    if LogLabel and LogLabel.Parent then
        local output = {}
        for i = 1, math.min(#logLines, 35) do
            table.insert(output, logLines[i].text)
        end
        LogLabel.Text = table.concat(output, "\n")
    end
end

--============================================================
-- FEATURE: AUTO PICK BEST HERO
--============================================================

local function AutoPickBest()
    local data = GetOwnedData()
    if not data then error("Data owned tidak ditemukan.") end

    local heroes = {}
    for key in pairs(data.owned) do
        local ok, power = pcall(function()
            local stats = Meta.FighterStats(data, key)
            return Meta.Power(stats)
        end)
        if ok and type(power) == "number" then
            table.insert(heroes, {key = key, power = power})
        end
    end

    table.sort(heroes, function(a, b) return a.power > b.power end)

    local teamSize = Defs.TeamSize or 4
    local bestTeam = {}
    for i = 1, math.min(teamSize, #heroes) do
        table.insert(bestTeam, heroes[i].key)
        log(("Pick %d: %s | Power %s"):format(i, heroes[i].key, tostring(heroes[i].power)))
    end
    if #bestTeam == 0 then error("Tidak ada hero dengan Power valid.") end

    local Net = require(RS.Shared.Net)
    Net.Event("SetTeam"):FireServer(bestTeam)
    log("Permintaan Auto Pick dikirim: " .. table.concat(bestTeam, ", "), "good")
end

--============================================================
-- FEATURE: AUTO UPGRADE DUPLICATES
--============================================================

local function AutoUpgradeDuplicates()
    local data = GetData(function(d)
        return type(d) == "table"
            and type(d.owned) == "table"
            and type(d.dupes) == "table"
    end)
    if not data then error("Data owned/dupes tidak ditemukan.") end

    local queue = {}
    for key, amount in pairs(data.dupes) do
        amount = tonumber(amount) or 0
        if amount > 0 then
            table.insert(queue, {key = key, amount = amount})
        end
    end
    table.sort(queue, function(a, b) return a.key < b.key end)

    local upgraded, failed = 0, 0
    log("Hero dengan dupe: " .. #queue)
    for _, entry in ipairs(queue) do
        local remaining = entry.amount
        log("Memproses dupe: " .. entry.key .. " (" .. remaining .. ")")
        while remaining > 0 do
            local ok, result = pcall(function()
                return LevelRemote:InvokeServer("dupe", entry.key)
            end)
            if not ok or type(result) ~= "table" or result.ok ~= true then
                failed += 1
                log("Upgrade dupe gagal: " .. entry.key .. " | " .. tostring(result), "bad")
                break
            end
            upgraded += 1
            local left = tonumber(result.left) or 0
            data.owned[entry.key] = result.stars
            data.dupes[entry.key] = left > 0 and left or nil
            remaining = left
            log(("Upgrade %s berhasil | Grade %s | Sisa %d"):format(
                entry.key, tostring(result.stars), left
            ), "good")
            task.wait(0.3)
        end
    end
    log(("Auto Upgrade Dupe selesai | Berhasil %d | Gagal %d"):format(upgraded, failed))
end

--============================================================
-- FEATURE: AUTO AWAKEN LEGENDARY+
--============================================================

local function AutoAwaken()
    local data = GetData(function(d)
        return type(d) == "table"
            and type(d.owned) == "table"
            and type(d.evo) == "table"
    end)
    if not data then error("Data owned/evo tidak ditemukan.") end

    local candidates = {}
    for key in pairs(data.owned) do
        local char = Defs.Chars[key]
        if char and tonumber(char.rarity) and char.rarity >= 3
            and not Defs.IsSecret(key) and data.evo[key] ~= true then
            local req = Defs.AwakenReq(key)
            local canAwaken, reason = Defs.CanAwaken(data, key)
            if req and canAwaken then
                table.insert(candidates, key)
            else
                log("Belum siap awaken: " .. key .. " | " .. tostring(reason), "warn")
            end
        end
    end

    local successCount, failedCount = 0, 0
    log("Hero siap awaken: " .. #candidates)
    for _, key in ipairs(candidates) do
        local ok, result = pcall(function()
            return EvolveRemote:InvokeServer(key)
        end)
        if ok and type(result) == "table" and result.ok then
            successCount += 1
            data.evo[key] = true
            log("Awaken berhasil: " .. key, "good")
        else
            failedCount += 1
            local message = ok and type(result) == "table"
                and (result.msg or "Ditolak server") or tostring(result)
            log("Awaken gagal: " .. key .. " | " .. tostring(message), "bad")
        end
        task.wait(CONFIG.RequestDelay)
    end
    log(("Auto Awaken selesai | Berhasil %d | Gagal %d"):format(successCount, failedCount))
end

--============================================================
-- FEATURE: AUTO UPGRADE EQUIPPED GEAR (ACTIVE TEAM)
--============================================================

local function AutoUpgradeEquippedGear()
    local data = GetGearData()
    if not data then error("Data team/gear/equip tidak ditemukan.") end

    local usedGear, gearList = {}, {}
    for _, hero in ipairs(data.team or {}) do
        local heroEquip = data.equip and data.equip[hero]
        if type(heroEquip) == "table" then
            for slot = 1, 20 do
                local gearId = heroEquip[slot]
                if type(gearId) == "string" and gearId ~= "" and not usedGear[gearId] then
                    usedGear[gearId] = true
                    table.insert(gearList, gearId)
                end
            end
        end
    end

    log("Gear aktif yang akan di-upgrade: " .. #gearList)
    for _, gearId in ipairs(gearList) do
        local ok, result = pcall(function()
            return GearRemote:InvokeServer("upgrade", gearId)
        end)
        if ok then
            log("Upgrade gear dikirim: " .. gearId .. " | " .. tostring(result), "good")
        else
            log("Upgrade gear gagal: " .. gearId .. " | " .. tostring(result), "bad")
        end
        task.wait(CONFIG.GearDelay)
    end
end

--============================================================
-- FEATURE: AUTO EQUIP BEST DPS GEAR
--============================================================

local function GetGearStats(gear)
    local s = gear and gear.s or {}
    return {
        atk = tonumber(s.atk) or 0,
        sp = tonumber(s.sp) or 0,
        critDmg = tonumber(s.critDmg) or 0
    }
end

local function GearDPS(gear)
    local s = GetGearStats(gear)
    return s.atk * (1 + s.sp) * (1 + s.critDmg)
end

local function AutoEquipBestDPS()
    local slotCount = Meta.GearSlots
    if type(slotCount) ~= "number" then error("Meta.GearSlots tidak valid.") end

    local data = GetGearData()
    if not data then error("Data gear tidak ditemukan.") end
    if type(data.team) ~= "table" or #data.team == 0 then error("Team aktif kosong.") end

    local team, teamSet = {}, {}
    for _, hero in ipairs(data.team) do
        if not teamSet[hero] then
            teamSet[hero] = true
            table.insert(team, hero)
        end
    end

    -- Lepas gear dari hero yang tidak sedang digunakan.
    for hero, slots in pairs(data.equip) do
        if not teamSet[hero] and type(slots) == "table" then
            for slot = 1, slotCount do
                local gearId = slots[slot]
                if gearId and gearId ~= "" then
                    local ok, result = pcall(function()
                        return GearRemote:InvokeServer("unequip", hero, slot)
                    end)
                    if ok then
                        log("Unequip hero nonaktif: " .. tostring(hero) .. " / " .. tostring(gearId))
                    else
                        log("Gagal unequip " .. tostring(gearId) .. ": " .. tostring(result), "bad")
                    end
                    task.wait(CONFIG.GearDelay)
                end
            end
        end
    end

    task.wait(1)
    data = GetGearData()
    if not data then error("Gagal refresh data gear.") end

    team, teamSet = {}, {}
    for _, hero in ipairs(data.team or {}) do
        if not teamSet[hero] then
            teamSet[hero] = true
            table.insert(team, hero)
        end
    end

    local plans, activeGear = {}, {}
    for _, hero in ipairs(team) do
        activeGear[hero] = {}
        local slots = data.equip[hero] or {}
        for slot = 1, slotCount do
            local gearId = slots[slot]
            if gearId and gearId ~= "" then activeGear[hero][gearId] = true end
        end
    end

    for _, hero in ipairs(team) do
        local equipped = data.equip[hero] or {}
        local heroTypes = {}

        for slot = 1, slotCount do
            local gearId = equipped[slot]
            local gear = gearId and gearId ~= "" and data.gear[gearId] or nil
            if gear then heroTypes[gear.t] = (heroTypes[gear.t] or 0) + 1 end
        end

        log("Menganalisis gear hero: " .. tostring(hero))
        for slot = 1, slotCount do
            local currentId = equipped[slot]
            local currentGear = currentId and currentId ~= "" and data.gear[currentId] or nil

            if currentGear then
                heroTypes[currentGear.t] = math.max(0, (heroTypes[currentGear.t] or 0) - 1)
            end

            local bestId, bestGear, bestScore = nil, nil, -math.huge
            for gearId, gear in pairs(data.gear) do
                local available = true
                for _, otherHero in ipairs(team) do
                    if otherHero ~= hero and activeGear[otherHero][gearId] then
                        available = false
                        break
                    end
                end

                local typeAvailable = (heroTypes[gear.t] or 0) == 0
                local valid
                if currentGear then
                    valid = gear.t == currentGear.t and GearDPS(gear) > GearDPS(currentGear)
                else
                    valid = true
                end

                if available and typeAvailable and valid then
                    local score = GearDPS(gear)
                    if score > bestScore then
                        bestScore, bestId, bestGear = score, gearId, gear
                    end
                end
            end

            if bestId then
                table.insert(plans, {
                    hero = hero, slot = slot, gearId = bestId, oldId = currentId
                })
                heroTypes[bestGear.t] = (heroTypes[bestGear.t] or 0) + 1
                activeGear[hero][bestId] = true
                log(("Plan %s slot %d: %s | DPS %.2f"):format(
                    tostring(hero), slot, tostring(bestId), bestScore
                ))
            elseif currentGear then
                heroTypes[currentGear.t] = (heroTypes[currentGear.t] or 0) + 1
            end
        end
    end

    log("Total rencana equip: " .. #plans)
    for index, plan in ipairs(plans) do
        local canEquip = true
        log(("Proses %d/%d: %s slot %d"):format(index, #plans, tostring(plan.hero), plan.slot))

        if plan.oldId and plan.oldId ~= "" then
            local ok, result = pcall(function()
                return GearRemote:InvokeServer("unequip", plan.hero, plan.slot)
            end)
            if not ok then
                canEquip = false
                log("Unequip gear lama gagal: " .. tostring(result), "bad")
            end
            task.wait(CONFIG.GearDelay)
        end

        if canEquip then
            local ok, result = pcall(function()
                return GearRemote:InvokeServer("equip", plan.hero, plan.slot, plan.gearId)
            end)
            if ok then
                log("Equip berhasil dikirim: " .. tostring(plan.gearId), "good")
            else
                log("Equip gagal: " .. tostring(result), "bad")
            end
        end
        task.wait(CONFIG.GearDelay)
    end
end

--============================================================
-- PAGES
--============================================================

local function showPage(name)
    selectedTab = name
    clearPage()
    PageTitle.Text = name

    if name == "Dashboard" then
        PageSubtitle.Text = "Ringkasan fitur otomatis."
        addSection("WELCOME BACK", "Pilih kategori di samping untuk menjalankan automation.")
        addAction("Auto Pick Best Hero", "Menghitung Power semua hero dan memilih tim terkuat.", AutoPickBest)
        addAction("Auto Upgrade Dupe", "Upgrade semua hero yang memiliki duplicate.", AutoUpgradeDuplicates)
        addAction("Auto Awaken", "Awaken hero Legendary ke atas yang memenuhi syarat.", AutoAwaken)
        addAction("Auto Equip Best DPS", "Optimasi gear berdasarkan skor DPS; slot kosong ikut diisi.", AutoEquipBestDPS)
        addAction("Auto Upgrade Gear", "Upgrade gear yang sedang dipakai hero di team aktif.", AutoUpgradeEquippedGear)
    elseif name == "Heroes" then
        PageSubtitle.Text = "Pengelolaan hero dan awakening."
        addSection("HERO MANAGEMENT", "Fitur ini memproses hero berdasarkan data game.")
        addAction("Auto Pick Best Hero", "Pilih hero dengan Power tertinggi sesuai kapasitas team.", AutoPickBest)
        addAction("Auto Upgrade Dupe", "Gunakan duplicate yang tersedia untuk menaikkan grade.", AutoUpgradeDuplicates)
        addAction("Auto Awaken Legendary+", "Awaken otomatis jika syarat game sudah terpenuhi.", AutoAwaken)
    elseif name == "Gear" then
        PageSubtitle.Text = "Optimasi gear berdasarkan DPS."
        addSection("GEAR OPTIMIZER", "Gear hero aktif diprioritaskan; gear hero nonaktif dapat diambil.")
        addAction("Auto Equip Best DPS", "Bandingkan tipe gear yang sama; tidak mengganti gear yang lebih lemah.", AutoEquipBestDPS)
        addAction("Auto Upgrade Equipped", "Upgrade gear yang sedang dipakai team aktif.", AutoUpgradeEquippedGear, CONFIG.Theme.Accent2)
    elseif name == "Logs" then
        PageSubtitle.Text = "Aktivitas dan hasil eksekusi."
        local logCard = make("Frame", {
            Size = UDim2.new(1, -5, 0, 330),
            BackgroundColor3 = CONFIG.Theme.Panel,
            BorderSizePixel = 0
        }, Page)
        corner(logCard, 10)
        padding(logCard, 10)
        LogLabel = make("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.Code,
            Text = "",
            TextSize = 10,
            TextColor3 = CONFIG.Theme.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = false
        }, logCard)
        local output = {}
        for i = 1, math.min(#logLines, 35) do table.insert(output, logLines[i].text) end
        LogLabel.Text = #output > 0 and table.concat(output, "\n") or "Belum ada aktivitas."
        local clear = make("TextButton", {
            Size = UDim2.fromOffset(100, 30),
            BackgroundColor3 = CONFIG.Theme.Panel2,
            Text = "CLEAR LOG",
            TextSize = 10,
            Font = Enum.Font.GothamBold,
            TextColor3 = CONFIG.Theme.Text
        }, Page)
        corner(clear, 8)
        clear.MouseButton1Click:Connect(function()
            table.clear(logLines)
            if LogLabel then LogLabel.Text = "Log dibersihkan." end
        end)
    end
end

local tabs = {"Dashboard", "Heroes", "Gear", "Logs"}
for index, name in ipairs(tabs) do
    local button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 37),
        BackgroundColor3 = name == selectedTab and CONFIG.Theme.Accent or CONFIG.Theme.Panel2,
        Text = name,
        TextSize = 11,
        Font = Enum.Font.GothamSemibold,
        TextColor3 = CONFIG.Theme.Text,
        LayoutOrder = index,
        AutoButtonColor = true
    }, Sidebar)
    corner(button, 8)
    button.MouseButton1Click:Connect(function()
        for _, item in ipairs(Sidebar:GetChildren()) do
            if item:IsA("TextButton") then
                item.BackgroundColor3 = item == button and CONFIG.Theme.Accent or CONFIG.Theme.Panel2
            end
        end
        showPage(name)
    end)
end

showPage("Dashboard")
log("Modern Hero Hub siap digunakan.", "good")
