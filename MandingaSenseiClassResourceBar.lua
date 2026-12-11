local addonName, addonTable = ...

local SCRB = CreateFrame("Frame")
local targetVisibilityBars = {}
local hadTarget

function addonTable.SetTargetVisibilitySubscription(bar, enabled)
    local subscription = enabled and true or nil
    if targetVisibilityBars[bar] == subscription then return end

    targetVisibilityBars[bar] = subscription
    if not next(targetVisibilityBars) then
        SCRB:UnregisterEvent("PLAYER_TARGET_CHANGED")
        hadTarget = nil
    elseif not SCRB:IsEventRegistered("PLAYER_TARGET_CHANGED") then
        hadTarget = UnitExists("target")
        SCRB:RegisterEvent("PLAYER_TARGET_CHANGED")
    end
end

local function UpdateTargetVisibility()
    local hasTarget = UnitExists("target")
    if hasTarget == hadTarget then return end
    hadTarget = hasTarget

    for bar in pairs(targetVisibilityBars) do
        local wasShown = bar:IsShown()
        bar:ApplyVisibilitySettings()
        if not wasShown and bar:IsShown() then
            bar:ApplyLayout()
            bar:UpdateDisplay()
        end
    end
end

------------------------------------------------------------
-- BAR FACTORY
------------------------------------------------------------
local function CreateBarInstance(config, parent, frameLevel)
    -- Initialize database
    if not MandingaSenseiClassResourceBarDB[config.dbName] then
        MandingaSenseiClassResourceBarDB[config.dbName] = {}
    end

    -- Create frame
    local bar = CreateFromMixins(config.mixin or addonTable.BarMixin)
    bar:Init(config, parent, frameLevel)

    -- Copy defaults if needed
    local curLayout = addonTable.LEM.GetActiveLayoutName() or "Default"
    if not MandingaSenseiClassResourceBarDB[config.dbName][curLayout] then
        MandingaSenseiClassResourceBarDB[config.dbName][curLayout] = CopyTable(bar.defaults)
    end

    bar:OnLoad()
    bar:GetFrame():SetScript("OnEvent", function(_, ...)
        bar:OnEvent(...)
    end)

    bar:ApplyVisibilitySettings()
    bar:ApplyLayout(nil, true)
    bar:UpdateDisplay(nil, true)

    return bar
end

------------------------------------------------------------
-- INITIALIZE BARS
------------------------------------------------------------
local function InitializeBar(config, frameLevel)
    local bar = CreateBarInstance(config, UIParent, math.max(0, frameLevel or 0))

    local defaults = CopyTable(addonTable.commonDefaults)
    for k, v in pairs(config.defaultValues or {}) do
        defaults[k] = v
    end

    local LEMSettingsLoader = CreateFromMixins(addonTable.LEMSettingsLoaderMixin)
    LEMSettingsLoader:Init(bar, defaults)
    LEMSettingsLoader:LoadSettings()

    return bar
end

SCRB:RegisterEvent("ADDON_LOADED")
SCRB:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_TARGET_CHANGED" then
        UpdateTargetVisibility()
    elseif event == "ADDON_LOADED" and arg1 == addonName then
        -- SavedVariables files execute before ADDON_LOADED. A copied legacy
        -- file can therefore supply the old global even though only the new
        -- name is declared for saving. Never overwrite an existing fork DB
        -- or mutate the original addon's settings table.
        if type(MandingaSenseiClassResourceBarDB) ~= "table" then
            MandingaSenseiClassResourceBarDB = type(SenseiClassResourceBarDB) == "table"
                and CopyTable(SenseiClassResourceBarDB) or {}
        end

        addonTable.barInstances = addonTable.barInstances or {}

        for _, config in pairs(addonTable.RegisteredBar or {}) do
            if config.loadPredicate == nil or (type(config.loadPredicate) == "function" and config.loadPredicate(config) == true) then
                local frame = InitializeBar(config, config.frameLevel or 1)
                addonTable.barInstances[config.frameName] = frame
            end
        end

        addonTable.SettingsRegistrar()
    end
end)
