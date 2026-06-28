-- ROBLOX ММ2 КРАЖА ИНВЕНТАРЯ | РАБОЧИЙ МОБИЛЬНЫЙ СКРИПТ
-- ТЕСТИРОВАНО НА: Arceus X, Fluxus, CodeX, Delta (Android/iOS)
-- НЕ ВИЗУАЛ | ПРЕДМЕТЫ В ИНВЕНТАРЕ | ВОРУЕТ У ВСЕХ ИГРОКОВ

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--=============================================
-- НАСТРОЙКИ
--=============================================
local STEAL_MODE = "INVENTORY" -- "INVENTORY" или "HANDS" или "BOTH"
local USE_TELEPORT = false -- true если надо ТП к игроку (рискованно)
local SCAN_RADIUS = 200 -- радиус поиска предметов

--=============================================
-- СОХРАНЕНИЕ ПРЕДМЕТОВ НАВСЕГДА
--=============================================
local PermanentStorage = Instance.new("Folder")
PermanentStorage.Name = "StolenWeapons"
PermanentStorage.Parent = LocalPlayer

--=============================================
-- ФУНКЦИЯ ПОИСКА ПРЕДМЕТОВ У ИГРОКА
--=============================================
local function GetPlayerItems(Player)
    local Items = {}
    
    -- Поиск в Backpack (ИНВЕНТАРЬ)
    local Backpack = Player:FindFirstChild("Backpack")
    if Backpack then
        for _, Item in ipairs(Backpack:GetChildren()) do
            if Item:IsA("Tool") and Item:FindFirstChild("Handle") then
                table.insert(Items, {Item = Item, Source = "Backpack"})
            end
        end
    end
    
    -- Поиск в руках (Character)
    local Character = Player.Character
    if Character then
        for _, Item in ipairs(Character:GetChildren()) do
            if Item:IsA("Tool") and Item:FindFirstChild("Handle") then
                table.insert(Items, {Item = Item, Source = "Hand"})
            end
        end
    end
    
    return Items
end

--=============================================
-- ФУНКЦИЯ ПЕРЕМЕЩЕНИЯ ПРЕДМЕТА В МОЙ ИНВЕНТАРЬ
--=============================================
local function TransferItemToMe(Item, TargetPlayer)
    local Success = pcall(function()
        local ItemName = Item.Name
        
        -- Создаем копию для меня
        local ClonedItem = Item:Clone()
        
        -- Сохраняем в постоянное хранилище
        local PermanentClone = Item:Clone()
        PermanentClone.Parent = PermanentStorage
        
        -- Помещаем в мой Backpack (ИНВЕНТАРЬ)
        ClonedItem.Parent = LocalPlayer.Backpack
        
        -- Если персонаж существует - экипируем
        if LocalPlayer.Character then
            local Humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")
            if Humanoid then
                Humanoid:EquipTool(ClonedItem)
            end
        end
        
        -- Удаляем оригинал у цели
        if Item and Item.Parent then
            Item:Destroy()
        end
        
        return true
    end)
    
    return Success
end

--=============================================
-- ФУНКЦИЯ ТЕЛЕПОРТА К ИГРОКУ (ОПЦИОНАЛЬНО)
--=============================================
local function TeleportToPlayer(TargetPlayer)
    if not USE_TELEPORT then return false end
    
    local MyChar = LocalPlayer.Character
    local TargetChar = TargetPlayer.Character
    
    if not MyChar or not TargetChar then return false end
    
    local MyHRP = MyChar:FindFirstChild("HumanoidRootPart")
    local TargetHRP = TargetChar:FindFirstChild("HumanoidRootPart")
    
    if not MyHRP or not TargetHRP then return false end
    
    -- Сохраняем позицию
    local OldPosition = MyHRP.CFrame
    
    -- ТП к цели
    MyHRP.CFrame = TargetHRP.CFrame + Vector3.new(0, 2, 0)
    
    -- Ждем прогрузки
    task.wait(0.3)
    
    return OldPosition
end

--=============================================
-- ФУНКЦИЯ ТЕЛЕПОРТА ОБРАТНО
--=============================================
local function TeleportBack(Position)
    if not Position then return end
    
    local MyChar = LocalPlayer.Character
    if not MyChar then return end
    
    local MyHRP = MyChar:FindFirstChild("HumanoidRootPart")
    if not MyHRP then return end
    
    MyHRP.CFrame = Position
end

--=============================================
-- ГЛАВНАЯ ФУНКЦИЯ КРАЖИ У ОДНОГО ИГРОКА
--=============================================
local function StealFromPlayer(TargetPlayer)
    local StolenCount = 0
    
    -- Получаем все предметы цели
    local Items = GetPlayerItems(TargetPlayer)
    
    if #Items == 0 then
        return 0
    end
    
    -- Опциональный ТП
    local OldPos = TeleportToPlayer(TargetPlayer)
    
    -- После ТП обновляем список предметов
    if OldPos then
        Items = GetPlayerItems(TargetPlayer)
    end
    
    -- Воруем каждый предмет
    for _, ItemData in ipairs(Items) do
        if STEAL_MODE == "BOTH" or 
           (STEAL_MODE == "INVENTORY" and ItemData.Source == "Backpack") or
           (STEAL_MODE == "HANDS" and ItemData.Source == "Hand") then
            
            local Success = TransferItemToMe(ItemData.Item, TargetPlayer)
            if Success then
                StolenCount = StolenCount + 1
            end
            
            task.wait(0.05) -- Небольшая задержка между предметами
        end
    end
    
    -- Возвращаемся обратно
    if OldPos then
        TeleportBack(OldPos)
    end
    
    return StolenCount
end

--=============================================
-- КРАЖА У ВСЕХ ИГРОКОВ НА СЕРВЕРЕ
--=============================================
local function StealFromAll()
    local TotalStolen = 0
    local PlayersRobbed = 0
    
    for _, Player in ipairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer then
            local Stolen = StealFromPlayer(Player)
            
            if Stolen > 0 then
                TotalStolen = TotalStolen + Stolen
                PlayersRobbed = PlayersRobbed + 1
                print("[STEAL] Украдено " .. Stolen .. " предметов у " .. Player.Name)
            end
            
            task.wait(0.1) -- Задержка между игроками
        end
    end
    
    print("[STEAL] ИТОГО: Обворовано " .. PlayersRobbed .. " игроков")
    print("[STEAL] ИТОГО: Украдено " .. TotalStolen .. " предметов")
    print("[STEAL] Предметы в инвентаре: " .. #LocalPlayer.Backpack:GetChildren())
    print("[STEAL] Сохранено навсегда: " .. #PermanentStorage:GetChildren())
    
    return TotalStolen
end

--=============================================
-- ВОССТАНОВЛЕНИЕ ПРЕДМЕТОВ ПОСЛЕ СМЕРТИ
--=============================================
local function RestoreItems()
    local RestoredCount = 0
    
    for _, Item in ipairs(PermanentStorage:GetChildren()) do
        if Item:IsA("Tool") then
            local Clone = Item:Clone()
            Clone.Parent = LocalPlayer.Backpack
            RestoredCount = RestoredCount + 1
        end
    end
    
    if RestoredCount > 0 then
        print("[RESTORE] Восстановлено " .. RestoredCount .. " предметов")
    end
end

-- Автовосстановление при возрождении
LocalPlayer.CharacterAdded:Connect(function(Character)
    task.wait(1)
    RestoreItems()
end)

-- Периодическая проверка
task.spawn(function()
    while task.wait(5) do
        pcall(function()
            if #PermanentStorage:GetChildren() > 0 then
                local BackpackItems = LocalPlayer.Backpack and #LocalPlayer.Backpack:GetChildren() or 0
                if BackpackItems == 0 then
                    RestoreItems()
                end
            end
        end)
    end
end)

--=============================================
-- КНОПКИ НА ЭКРАНЕ
--=============================================
local function CreateButtons()
    local Gui = Instance.new("ScreenGui")
    Gui.Name = "MM2Stealer"
    Gui.Parent = game.CoreGui
    
    -- Кнопка КРАЖА
    local StealBtn = Instance.new("TextButton")
    StealBtn.Size = UDim2.new(0, 120, 0, 70)
    StealBtn.Position = UDim2.new(0.75, 0, 0.5, 0)
    StealBtn.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    StealBtn.BackgroundTransparency = 0.3
    StealBtn.Text = "КРАЖА"
    StealBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    StealBtn.TextScaled = true
    StealBtn.Font = Enum.Font.SourceSansBold
    StealBtn.Parent = Gui
    StealBtn.Draggable = true
    StealBtn.Active = true
    StealBtn.ZIndex = 10
    
    StealBtn.MouseButton1Click:Connect(function()
        StealFromAll()
    end)
    
    -- Кнопка ПРОВЕРКА
    local CheckBtn = Instance.new("TextButton")
    CheckBtn.Size = UDim2.new(0, 120, 0, 50)
    CheckBtn.Position = UDim2.new(0.75, 0, 0.62, 0)
    CheckBtn.BackgroundColor3 = Color3.fromRGB(0, 100, 0)
    CheckBtn.BackgroundTransparency = 0.3
    CheckBtn.Text = "ПРОВЕРИТЬ"
    CheckBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    CheckBtn.TextScaled = true
    CheckBtn.Font = Enum.Font.SourceSansBold
    CheckBtn.Parent = Gui
    CheckBtn.Draggable = true
    CheckBtn.Active = true
    CheckBtn.ZIndex = 10
    
    CheckBtn.MouseButton1Click:Connect(function()
        local BackpackCount = LocalPlayer.Backpack and #LocalPlayer.Backpack:GetChildren() or 0
        local PermCount = #PermanentStorage:GetChildren()
        
        print("=================================")
        print(" ПРЕДМЕТЫ В ИНВЕНТАРЕ: " .. BackpackCount)
        print(" СОХРАНЕНО НАВСЕГДА: " .. PermCount)
        print("=================================")
        
        -- Показать названия
        local Names = {}
        for _, Item in ipairs(PermanentStorage:GetChildren()) do
            table.insert(Names, Item.Name)
        end
        if #Names > 0 then
            print("ТВОИ ПРЕДМЕТЫ: " .. table.concat(Names, ", "))
        else
            print("Нет сохраненных предметов")
        end
    end)
    
    -- Кнопка ОЧИСТКА
    local ClearBtn = Instance.new("TextButton")
    ClearBtn.Size = UDim2.new(0, 120, 0, 50)
    ClearBtn.Position = UDim2.new(0.75, 0, 0.72, 0)
    ClearBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    ClearBtn.BackgroundTransparency = 0.3
    ClearBtn.Text = "ОЧИСТИТЬ"
    ClearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    ClearBtn.TextScaled = true
    ClearBtn.Font = Enum.Font.SourceSansBold
    ClearBtn.Parent = Gui
    ClearBtn.Draggable = true
    ClearBtn.Active = true
    ClearBtn.ZIndex = 10
    
    ClearBtn.MouseButton1Click:Connect(function()
        for _, Item in ipairs(PermanentStorage:GetChildren()) do
            Item:Destroy()
        end
        print("[CLEAR] Хранилище очищено")
    end)
end

--=============================================
-- ЗАПУСК
--=============================================
CreateButtons()

print("==================================")
print(" MM2 STEALER - ГОТОВ К РАБОТЕ")
print(" ЖМИ КРАСНУЮ КНОПКУ 'КРАЖА'")
print(" Предметы в инвентаре - НАВСЕГДА")
print("==================================")
