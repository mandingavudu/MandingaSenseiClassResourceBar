local _, addonTable = ...

function addonTable:IsTertiaryGlowEnabled(key)
    local settings = MandingaSenseiClassResourceBarDB and MandingaSenseiClassResourceBarDB._Settings
    local enabled = settings and settings.TertiaryGlows
    return not enabled or enabled[key] ~= false
end

function addonTable:GetOverrideHealthBarColor()
    local color = self:GetHealthBarColor()

    local settings = MandingaSenseiClassResourceBarDB and MandingaSenseiClassResourceBarDB["_Settings"]
    local powerColors = settings and settings["HealthColors"]
    local overrideColor = powerColors and powerColors["HEALTH"]

    if overrideColor then
        if overrideColor.r then color.r = overrideColor.r end
        if overrideColor.g then color.g = overrideColor.g end
        if overrideColor.b then color.b = overrideColor.b end
        if overrideColor.a then color.a = overrideColor.a end
    end

    return color
end

function addonTable:GetHealthBarColor()
    return { r = 0, g = 1, b = 0 }
end

function addonTable:GetOverrideResourceColor(resource)
    local color, settingKey = self:GetResourceColor(resource)

    local settings = MandingaSenseiClassResourceBarDB and MandingaSenseiClassResourceBarDB["_Settings"]
    local powerColors = settings and settings["PowerColors"]
    local overrideColor = powerColors and powerColors[settingKey or resource]

    if overrideColor then
        if overrideColor.r then color.r = overrideColor.r end
        if overrideColor.g then color.g = overrideColor.g end
        if overrideColor.b then color.b = overrideColor.b end
        if overrideColor.a then color.a = overrideColor.a end
    end

    return color
end

local runeResourceBySpec = {
    [250] = Enum.PowerType.RuneBlood,
    [251] = Enum.PowerType.RuneFrost,
    [252] = Enum.PowerType.RuneUnholy,
}

function addonTable:GetResourceColor(resource)
    -- Resolve specialization and form before selecting a resource color.
    if resource == "STAGGER" then
        local stagger = UnitStagger("player") or 0
        local maxHealth = UnitHealthMax("player") or 1

        if issecretvalue(stagger) or issecretvalue(maxHealth) or maxHealth <= 0 then
            resource = "STAGGER_LOW"
        else
            local staggerPercent = (stagger / maxHealth) * 100
            if staggerPercent < 30 then
                resource = "STAGGER_LOW"
            elseif staggerPercent < 60 then
                resource = "STAGGER_MEDIUM"
            else
                resource = "STAGGER_HEAVY"
            end
        end
    elseif resource == "SOUL_FRAGMENTS" then
        if C_UnitAuras.GetPlayerAuraBySpellID(1217607) ~= nil then -- Void Metamorphosis
            resource = "SOUL_FRAGMENTS_VOID_META"
        end
    elseif resource == Enum.PowerType.Runes then
        local spec = C_SpecializationInfo.GetSpecialization()
        local specID = C_SpecializationInfo.GetSpecializationInfo(spec)
        resource = runeResourceBySpec[specID] or resource
    end

    local color = nil
    local settingKey = nil

    local powerName = nil
    for name, value in pairs(Enum.PowerType) do
        if value == resource then
            -- LunarPower -> LUNAR_POWER
            powerName = name:gsub("(%u)", "_%1"):gsub("^_", ""):upper()
            break;
        end
    end

    if resource == "STAGGER_LOW" then
        color = GetPowerBarColor("STAGGER").green
        settingKey = resource
    elseif resource == "STAGGER_MEDIUM" then
        color = GetPowerBarColor("STAGGER").yellow
        settingKey = resource
    elseif resource == "STAGGER_HEAVY" then
        color = GetPowerBarColor("STAGGER").red
        settingKey = resource
    elseif resource == "STAGGER_EXTREME_1" then
        color = { r = 0.000, g = 0.400, b = 1.000 }
    elseif resource == "STAGGER_EXTREME_2" then
        color = { r = 0.027, g = 0.110, b = 0.384 }
    elseif resource == "STAGGER_EXTREME_3" then
        color = { r = 0.000, g = 0.000, b = 0.000 }
    elseif resource == "SOUL_FRAGMENTS" then
        color = { r = 0.278, g = 0.125, b = 0.796, atlas = "UF-DDH-VoidMeta-Bar-Ready" }
    elseif resource == "SOUL_FRAGMENTS_VOID_META" then
        color = { r = 0.037, g = 0.220, b = 0.566, atlas = "UF-DDH-CollapsingStar-Bar-Ready" }
        settingKey = resource
    elseif resource == "SOUL_FRAGMENTS_GROUND" then
        color = { r = 0.027, g = 0.110, b = 0.384 }
    elseif resource == "SOUL_FRAGMENTS_VENGEANCE" then
        color = { r = 0.341, g = 0.063, b = 0.459 }
    elseif resource == Enum.PowerType.RuneBlood then
        color = { r = 1.0, g = 0.2, b = 0.3 }
        settingKey = resource
    elseif resource == Enum.PowerType.RuneFrost then
        color = { r = 0.0, g = 0.6, b = 1.0 }
        settingKey = resource
    elseif resource == Enum.PowerType.RuneUnholy then
        color = { r = 0.1, g = 1.0, b = 0.1 }
        settingKey = resource
    elseif resource == Enum.PowerType.Essence then
        color = GetPowerBarColor("FUEL")
    elseif resource == Enum.PowerType.ComboPoints then
        color = { r = 0.878, g = 0.176, b = 0.180 }
    elseif resource == "OVERCHARGED_COMBO_POINTS" then
        color = { r = 0.169, g = 0.733, b = 0.992 }
    elseif resource == Enum.PowerType.Chi then
        color = { r = 0.024, g = 0.741, b = 0.784 }
    elseif resource == "MAELSTROM_WEAPON" then
        color = { r = 0, g = 0.5, b = 1 }
    elseif resource == "MAELSTROM_WEAPON_ABOVE_5" then
        color = { r = 1, g = 0.5, b = 0 }
    elseif resource == "TIP_OF_THE_SPEAR" then
        color = { r = 0.6, g = 0.8, b = 0.2 }
    elseif resource == "WHIRLWIND" then
        color = { r = 0.2, b = 0.8, g = 0.2 }
    elseif resource == "SHIELD_OF_THE_RIGHTEOUS" then
        color = { r = 0.412, g = 0.212, b = 0.686 }
    elseif resource == "COUP_DE_GRACE" then
        color = { r = 0.878, g = 0.412, b = 0.145 }
    elseif resource == "ROLL_THE_BONES" then
        color = { r = 230 / 255, g = 0, b = 0 } -- #E60000
    elseif resource == "GLOW_ROLL_THE_BONES" then
        color = { r = 1, g = 215 / 255, b = 0 } -- #FFD700
    elseif resource == "LESSER_GHOULS" then
        color = { r = 0.118, g = 0.396, b = 0.631 }
    elseif resource == "BONE_SHIELD" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "GLOW_BONE_SHIELD" then
        color = { r = 1.000, g = 0.000, b = 0.000 }
    elseif resource == "GLOW_CONSECRATION" then
        color = { r = 1.000, g = 0.820, b = 0.000 }
    elseif resource == "GLOW_MOMENT_OF_CRAVING" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "GLOW_FESTERING_SCYTHE" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "VOIDFALL" then
        color = { r = 0.600, g = 0.200, b = 0.800 }
    elseif resource == "ART_OF_THE_GLAIVE" then
        color = { r = 0.800, g = 0.250, b = 0.720 }
    elseif resource == "ART_OF_THE_GLAIVE_OVERFLOW" then
        color = { r = 1, g = 0.5, b = 0 }
    elseif resource == "ART_OF_THE_GLAIVE_GROUND_SOULS" then
        color = { r = 0.52, g = 0.52, b = 0.52 }
    elseif resource == "GLOW_REAVERS_GLAIVE" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "GLOW_VOIDFALL" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "VOIDFALL_DIVIDER" then
        color = { r = 1.000, g = 1.000, b = 1.000 }
    elseif resource == "ICICLES" then
        color = { r = 0.020, g = 0.714, b = 0.910 }
    end

    -- If not custom, try with power name or id
    return CopyTable(color or GetPowerBarColor(powerName) or GetPowerBarColor(resource) or { r = 1, g = 1, b = 1 }), settingKey
end
