local _, addonTable = ...

local AuraStackBar = {}
addonTable.AuraStackBar = AuraStackBar
AuraStackBar.GROUND_SOUL_MAX = 10
AuraStackBar.VENGEANCE_SOUL_MAX = 6

local KEEP_IT_ROLLING_SPELL_ID = 381989
local SHIELD_OF_THE_RIGHTEOUS_AURA_ID = 132403
local SHIELD_OF_THE_RIGHTEOUS_MAX_TEXT = "13.5"
local ART_OF_THE_GLAIVE_AURA_ID = 444661
local GROUND_SOULS_AURA_ID = 203981
local VOID_GROUND_SOULS_AURA_ID = 1245577
local ART_OF_THE_GLAIVE_SEGMENT_LIMIT = 10
local groundSoulAuras = { [GROUND_SOULS_AURA_ID] = true, [VOID_GROUND_SOULS_AURA_ID] = true }

local fillEdges = {
    HORIZONTAL = { start = "LEFT", finish = "RIGHT" },
    VERTICAL = { start = "BOTTOM", finish = "TOP" },
}

local reaversGlaiveSpells = {
    [577] = { throwGlaive = 185123, reaversGlaive = 442294 }, -- Havoc
    [581] = { throwGlaive = 204157, reaversGlaive = 1283344 }, -- Vengeance
}

-- Each Roll the Bones buff represents an entire rank of the roll.
local rollTheBonesPhases = {
    { id = 1214933, value = 1 }, -- One of a Kind
    { id = 1214934, value = 2 }, -- Double Trouble
    { id = 1214935, value = 3, glow = true }, -- Triple Threat
    { id = 1214937, value = 4, glow = true }, -- Jackpot
}

function AuraStackBar:GetBoneShieldMax()
    return C_SpellBook.IsSpellKnown(374715) and 12 or 10
end

function AuraStackBar:GetArtOfTheGlaiveSegments(maximum)
    return math.min(maximum, ART_OF_THE_GLAIVE_SEGMENT_LIMIT)
end

-- Compile the shared bar text template into engine-owned numeric components.
-- The engine performs percentage arithmetic on the restricted aura count.
local function getTextBinding(bar, template, resource, maximum, precision)
    local tags = bar:GetTagValues(resource, maximum, 0, precision)
    local components = {}
    local format = template:gsub("%%", "%%%%"):gsub("%[.-%]", function(tag)
        if tag == "[percent]" and resource == "SOUL_FRAGMENTS_VENGEANCE" then
            return ""
        end
        if tag == "[current]" or tag == "[percent]" then
            local percent = tag == "[percent]"
            components[#components + 1] = {
                div = percent and maximum / 100 or 1,
                step = percent and 10 ^ -precision or 1,
                rounding = Enum.NumericRuleFormatRounding.Nearest,
            }
            return percent and ("%." .. precision .. "f") or "%d"
        end
        local value = tags[tag] and tags[tag]() or ""
        return value:gsub("%%", "%%%%")
    end)
    return { threshold = 0, format = format, components = components,
        max = resource == "ART_OF_THE_GLAIVE" and maximum or nil }
end

local function getShieldDurationTextFormat(template, precision)
    local property = Enum.DurationTextBindingProperty
    local properties = {
        ["[current]"] = property.RemainingDuration,
        ["[percent]"] = property.RemainingPercent,
    }
    local components = {}
    local formatString = template:gsub("%[.-%]", function(tag)
        if tag == "[max]" then return SHIELD_OF_THE_RIGHTEOUS_MAX_TEXT end
        local sample = properties[tag]
        if not sample then return "" end

        local formatter = C_StringUtil.CreateNumericRuleFormatter()
        formatter:SetBreakpoints({ {
            threshold = 0,
            format = "%." .. precision .. "f",
            components = { {
                div = tag == "[percent]" and 0.01 or 1,
                step = 10 ^ -precision,
                rounding = Enum.NumericRuleFormatRounding.Nearest,
            } },
        } })
        components[#components + 1] = { property = sample, formatter = formatter }
        return "{}"
    end)
    if #components > 0 then return { formatString = formatString, components = components } end
end

local function restricted()
    return InCombatLockdown() or (C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret())
end

function AuraStackBar:CanBindResource(resource)
    return C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")
        and (resource == "ROLL_THE_BONES" or C_StringUtil and C_StringUtil.CreateNumericRuleFormatter)
end

local function retire(container)
    if container then
        container:Hide()
        container:SetEnabled(false)
    end
end

local function hideZeroTextLayer(layer)
    if layer and layer.frame:IsShown() then
        layer.frame:Hide()
        layer.frame:SetIsFrameBuffer(false)
    end
end

local function createZeroTextLayer(bar, text, fontSize, createText, phases)
    if not (bar.Frame.SetIsFrameBuffer and bar.Frame.SetFlattensRenderLayers) then return end

    local auraIDs = {}
    for _, phase in ipairs(phases) do
        auraIDs[phase.id] = true
    end
    local anchor = bar.TextFrame
    local padding = fontSize + 4
    local width, height = anchor:GetSize()
    local frame = CreateFrame("Frame", nil, bar.Frame)
    frame:Hide()
    frame:SetPoint("CENTER", anchor, "CENTER")
    frame:SetSize(width + 2 * padding, height + 2 * padding)
    frame:SetFrameLevel(bar.BorderFrame:GetFrameLevel() + 1)
    frame:SetFlattensRenderLayers(true)
    createText(frame, anchor):SetText(text)

    local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
    container:SetPoint("CENTER", frame, "CENTER")
    container:AddAuraSlot("clearZeroText", "HELPFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = auraIDs },
        initializeFrame = function(button)
            button:SetAllPoints(frame)
            button:SetFrameLevel(frame:GetFrameLevel() + 1)
            if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end

            -- Clear only the zero text's framebuffer whenever the aura is shown.
            local cover = button:CreateTexture(nil, "OVERLAY")
            cover:SetAllPoints(button)
            cover:SetColorTexture(0, 0, 0, 0)
            cover:SetBlendMode("DISABLE")
        end,
    })
    container:SetEnabled(true)
    container:SetUnit("player")
    return { frame = frame, container = container }
end

-- The spell overlay signal remains readable during combat. Outside restrictions,
-- prefer the actual buff so login and talent changes start in the correct state.
function AuraStackBar:UpdateGroundSoulProc(bar)
    local indicators = bar._groundSoulIndicators
    if not indicators then return end
    local color = addonTable:GetOverrideResourceColor("GLOW_MOMENT_OF_CRAVING")
    indicators.glow:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
    local active = false
    if not restricted() then
        active = C_UnitAuras.GetPlayerAuraBySpellID(1238495) ~= nil
    elseif C_SpellActivationOverlay then
        active = C_SpellActivationOverlay.IsSpellOverlayed(1226019)
            or C_SpellActivationOverlay.IsSpellOverlayed(1245453)
            or C_SpellActivationOverlay.IsSpellOverlayed(1238495)
    end
    indicators.marker:SetShown(not active)
    indicators.glow:SetShown(active)
end

function AuraStackBar:LayoutGroundSoulIndicators(bar)
    local indicators = bar._groundSoulIndicators
    if not indicators then
        indicators = CreateFrame("Frame", nil, bar.Frame)
        bar._groundSoulIndicators = indicators
        indicators.marker = indicators:CreateTexture(nil, "OVERLAY")
        indicators.marker:SetColorTexture(1, 1, 1, 1)
        local glow = CreateFrame("Frame", nil, indicators, "BackdropTemplate")
        indicators.glow = glow
        glow:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT", -1, 1)
        glow:SetPoint("BOTTOMRIGHT", bar.StatusBar, "BOTTOMRIGHT", 1, -1)
        glow:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
        glow:Hide()
        indicators:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
        indicators:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
        indicators:RegisterEvent("PLAYER_ENTERING_WORLD")
        indicators:RegisterEvent("PLAYER_REGEN_ENABLED")
        indicators:RegisterEvent("PLAYER_REGEN_DISABLED")
        indicators:RegisterUnitEvent("UNIT_AURA", "player")
        indicators:SetScript("OnEvent", function() self:UpdateGroundSoulProc(bar) end)
    end
    indicators:SetAllPoints(bar.StatusBar)
    indicators:SetFrameStrata(bar.Frame:GetFrameStrata())
    indicators:SetFrameLevel(bar.BorderFrame:GetFrameLevel() + 1)
    local width, height = bar.StatusBar:GetSize()
    local fraction = bar.StatusBar:GetReverseFill() and 0.6 or 0.4
    local marker = indicators.marker
    marker:ClearAllPoints()
    if bar.StatusBar:GetOrientation() == "VERTICAL" then
        marker:SetSize(width, 2)
        marker:SetPoint("CENTER", bar.StatusBar, "BOTTOMLEFT", width / 2, height * fraction)
    else
        marker:SetSize(2, height)
        marker:SetPoint("CENTER", bar.StatusBar, "BOTTOMLEFT", width * fraction, height / 2)
    end
    self:UpdateGroundSoulProc(bar)
end

function AuraStackBar:UpdateSanguineGroundGlow(bar)
    local glow = bar._sanguineGroundGlow
    if not addonTable:IsTertiaryGlowEnabled("GLOW_BONE_SHIELD")
        or not C_SpellBook.IsSpellKnown(391458) then -- Sanguine Ground talent
        if glow then glow:Hide() end
        return
    end
    local aura, available = addonTable:GetTrackedPlayerAura(188290) -- Death and Decay player buff
    if not available then addonTable:WarnAuraTracking(bar, 188290) end
    if not aura then
        if glow then glow:Hide() end
        return
    end
    if not glow then
        glow = CreateFrame("Frame", nil, bar.Frame, "BackdropTemplate")
        bar._sanguineGroundGlow = glow
        glow:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT", -1, 1)
        glow:SetPoint("BOTTOMRIGHT", bar.StatusBar, "BOTTOMRIGHT", 1, -1)
        glow:SetBackdrop({edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], edgeSize = 12})
    end
    local color = addonTable:GetOverrideResourceColor("GLOW_BONE_SHIELD")
    glow:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
    glow:SetFrameLevel(bar.BorderFrame:GetFrameLevel() + 1)
    glow:Show()
end

local function createAuraGlow(parent, anchor, level, color)
    local glow = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    glow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -1, 1)
    glow:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 1, -1)
    glow:SetFrameLevel(level)
    glow:SetBackdrop({edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], edgeSize = 12})
    glow:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
    return glow
end

local function updateReaversGlaiveGlow(bar)
    local spec = C_SpecializationInfo.GetSpecialization()
    local spells = spec and reaversGlaiveSpells[C_SpecializationInfo.GetSpecializationInfo(spec)]
    -- The readiness aura has no icon. Read the spell that replaces Throw Glaive.
    local overrideID = spells and C_Spell.GetOverrideSpell(spells.throwGlaive)
    local glow = bar._reaversGlaiveGlow
    if not spells or issecretvalue(overrideID) or overrideID ~= spells.reaversGlaive then
        if glow then glow:Hide() end
        return
    end

    local color = addonTable:GetOverrideResourceColor("GLOW_REAVERS_GLAIVE")
    local level = bar.StatusBar:GetFrameLevel() + 3
    if not glow then
        glow = createAuraGlow(bar.Frame, bar.StatusBar, level, color)
        bar._reaversGlaiveGlow = glow
    else
        glow:SetFrameLevel(level)
        glow:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
    end
    glow:Show()
end

local function maskStackFill(fill, anchor, mask)
    local width, height = anchor:GetSize()
    local vertical = anchor:GetOrientation() == "VERTICAL"
    local clip = fill:CreateMaskTexture()
    clip:SetTexture(mask)
    clip:SetPoint("CENTER", anchor, "CENTER")
    clip:SetSize(vertical and height or width, vertical and width or height)
    clip:SetRotation(vertical and math.rad(90) or 0)
    local texture = fill:GetStatusBarTexture()
    texture:AddMaskTexture(clip)
    return texture
end

local function addGlaiveStackLayer(container, anchor, mask, maximum, barsWide, layer)
    local orientation = anchor:GetOrientation()
    local reverse = anchor:GetReverseFill()
    local edges = fillEdges[orientation]
    local start = reverse and edges.finish or edges.start
    local finish = reverse and edges.start or edges.finish
    local width, height = anchor:GetSize()
    local vertical = orientation == "VERTICAL"
    local offset = layer.offset * (vertical and height or width) * (reverse and -1 or 1)
    local level = anchor:GetFrameLevel() + 1
    local fillTexture
    container:AddAuraSlot(layer.name, "HELPFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = layer.auraIDs },
        initializeFrame = function(button)
            button:SetPoint("TOPLEFT", anchor, "TOPLEFT")
            button:SetSize(width, height)
            button:SetFrameLevel(level)
            button:SetClipsChildren(true)
            if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end

            local fill = CreateFrame("StatusBar", nil, button)
            fill:SetPoint(start, layer.after or anchor, layer.after and finish or start,
                vertical and 0 or offset, vertical and offset or 0)
            fill:SetSize(vertical and width or width * barsWide, vertical and height * barsWide or height)
            fill:SetFrameLevel(level)
            fill:SetStatusBarTexture(anchor:GetStatusBarTexture():GetTexture())
            fill:SetStatusBarColor(layer.color.r, layer.color.g, layer.color.b, layer.color.a or 1)
            fill:SetOrientation(orientation)
            fill:SetReverseFill(reverse)
            fillTexture = maskStackFill(fill, anchor, mask)
            fill:SetMinMaxValues(0, maximum)
            fill:SetValue(0)
            button:SetApplicationBar(fill, { maxApplications = maximum })
        end,
    })
    return fillTexture
end

local function addArtOfTheGlaiveLayers(container, anchor, mask, maximum, segments, overflowColor, groundSoulColor)
    local barsWide = maximum / segments
    -- Offset the 20-stack fill by one bar so only stacks 11–20 enter the visible area.
    local consumedTexture = addGlaiveStackLayer(container, anchor, mask, maximum, barsWide, {
        name = "artOfTheGlaiveOverflow", auraIDs = { [ART_OF_THE_GLAIVE_AURA_ID] = true },
        color = overflowColor, offset = -1,
    })
    -- Both previews follow the consumed fill edge, with one clipped preview per lap.
    addGlaiveStackLayer(container, anchor, mask, maximum, barsWide, {
        name = "groundSoulOverflow", auraIDs = groundSoulAuras, color = groundSoulColor,
        after = consumedTexture, offset = 0,
    })
    addGlaiveStackLayer(container, anchor, mask, maximum, barsWide, {
        name = "groundSoulPreview", auraIDs = groundSoulAuras, color = groundSoulColor,
        after = consumedTexture, offset = 1,
    })
end

local function createRollTheBonesGlow(bar, strata, level, color)
    -- Blizzard controls the slot's visibility. Apply cooldown alpha on its
    -- addon-owned ancestor, outside the aura button's forbidden partition.
    local frame = CreateFrame("Frame", nil, bar.Frame)
    frame:SetAllPoints(bar.StatusBar)
    frame:SetFrameStrata(strata)
    frame:SetFrameLevel(level)
    frame:SetAlpha(0)

    local includeSpellIDs = {}
    for _, phase in ipairs(rollTheBonesPhases) do
        if phase.glow then includeSpellIDs[phase.id] = true end
    end
    local container
    local ok, err = pcall(function()
        container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
        container:SetAllPoints(frame)
        container:SetFrameStrata(strata)
        container:SetFrameLevel(level)
        container:AddAuraSlot("rollTheBonesGlow", "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = includeSpellIDs },
            initializeFrame = function(button)
                button:SetAllPoints(frame)
                button:SetFrameStrata(strata)
                button:SetFrameLevel(level)
                if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
                createAuraGlow(button, frame, level, color)
            end,
        })
        container:SetEnabled(true)
        container:SetUnit("player")
        container:UpdateAllAuras()
    end)
    if not ok then
        retire(container)
        frame:Hide()
        print("MandingaSenseiClassResourceBar: could not bind the Roll the Bones glow. " .. tostring(err))
        return
    end
    return { frame = frame, container = container }
end

function AuraStackBar:UpdateRollTheBonesGlow(bar)
    local glow = bar._rollTheBonesGlow
    if not glow then return end

    local cooldown
    if addonTable:IsTertiaryGlowEnabled("GLOW_ROLL_THE_BONES")
        and C_SpellBook.IsSpellKnown(KEEP_IT_ROLLING_SPELL_ID)
        and C_Spell.IsSpellUsable(KEEP_IT_ROLLING_SPELL_ID) then
        cooldown = C_Spell.GetSpellCooldown(KEEP_IT_ROLLING_SPELL_ID)
    end

    local enabled = cooldown and cooldown.isEnabled
    local duration = enabled and cooldown.isActive and C_Spell.GetSpellCooldownDuration(KEEP_IT_ROLLING_SPELL_ID, true)
    if duration then
        glow.frame:SetAlphaFromBoolean(duration:IsActive(), 0, 1)
    else
        glow.frame:SetAlpha(enabled and not cooldown.isActive and 1 or 0)
    end
end

-- Blizzard owns the visibility and values of the bound aura frames.
-- Rebuild their bindings only when aura restrictions are inactive.
function AuraStackBar:Update(bar, layoutName)
    bar.StatusBar:SetAlpha(0)
    bar.TextValue:SetText("")
    local resource = bar:GetResource()
    local shieldDuration = resource == "SHIELD_OF_THE_RIGHTEOUS"
    local groundSouls = resource == "SOUL_FRAGMENTS_GROUND"
    local vengeanceSouls = resource == "SOUL_FRAGMENTS_VENGEANCE"
    local artOfTheGlaive = resource == "ART_OF_THE_GLAIVE"
    if artOfTheGlaive then
        updateReaversGlaiveGlow(bar)
    elseif bar._reaversGlaiveGlow then
        bar._reaversGlaiveGlow:Hide()
    end
    if resource == "BONE_SHIELD" then
        self:UpdateSanguineGroundGlow(bar)
    elseif bar._sanguineGroundGlow then
        bar._sanguineGroundGlow:Hide()
    end
    if groundSouls then
        self:UpdateGroundSoulProc(bar)
    elseif resource == "ROLL_THE_BONES" then
        self:UpdateRollTheBonesGlow(bar)
    end
    if restricted() then return end

    local data = bar:GetData(layoutName)
    if not data then return end
    local defaults = bar.defaults
    local width, height = bar.StatusBar:GetSize()
    local font, size, flags = bar.TextValue:GetFont()
    local r, g, b, a = bar.StatusBar:GetStatusBarColor()
    local tr, tg, tb, ta = bar.TextValue:GetTextColor()
    local texture = bar.StatusBar:GetStatusBarTexture():GetTexture()
    local align = data.textAlign or defaults.textAlign or "CENTER"
    local boneShield = resource == "BONE_SHIELD"
    local lesserGhouls = resource == "LESSER_GHOULS"
    local rollTheBones = resource == "ROLL_THE_BONES"
    local fourSegments = resource == "COUP_DE_GRACE" or rollTheBones
    local voidfall = resource == "VOIDFALL"
    local maximum = artOfTheGlaive and bar:GetResourceValue(resource)
        or shieldDuration and 0 -- The native duration bar sets its own scale.
        or vengeanceSouls and self.VENGEANCE_SOUL_MAX
        or boneShield and self:GetBoneShieldMax() or lesserGhouls and 8 or voidfall and 3 or fourSegments and 4 or self.GROUND_SOUL_MAX
    local fillMaximum = artOfTheGlaive and self:GetArtOfTheGlaiveSegments(maximum) or maximum
    local fixedStackText = voidfall or artOfTheGlaive
    local template = fixedStackText and "[current]/[max]" or bar:GetTextFormat(data, resource)
    local precision = not fixedStackText and data.textPrecision and math.max(0, #data.textPrecision - 3) or 0
    local showText = data.showText == true
    local smoothProgress = data.smoothProgress
    if smoothProgress == nil then smoothProgress = defaults.smoothProgress end
    local interpolation = vengeanceSouls and smoothProgress and Enum.StatusBarInterpolation.ExponentialEaseOut or nil
    local style = addonTable.maskAndBorderStyles[data.maskAndBorderStyle or defaults.maskAndBorderStyle]
    local mask = style and style.mask or [[Interface\AddOns\MandingaSenseiClassResourceBar\Textures\Specials\white.png]]
    local orientation = bar.StatusBar:GetOrientation()
    local reverse = bar.StatusBar:GetReverseFill()
    local strata = bar.Frame:GetFrameStrata()
    local level = bar.StatusBar:GetFrameLevel()
    bar.BorderFrame:SetFrameLevel(level + 2)
    local groundSoulColor
    local glowColor
    local overflowColor
    if artOfTheGlaive and maximum > fillMaximum then
        overflowColor = addonTable:GetOverrideResourceColor("ART_OF_THE_GLAIVE_OVERFLOW")
        groundSoulColor = addonTable:GetOverrideResourceColor("ART_OF_THE_GLAIVE_GROUND_SOULS")
    elseif voidfall then
        glowColor = addonTable:GetOverrideResourceColor("GLOW_VOIDFALL")
    elseif rollTheBones and addonTable:IsTertiaryGlowEnabled("GLOW_ROLL_THE_BONES") then
        glowColor = addonTable:GetOverrideResourceColor("GLOW_ROLL_THE_BONES")
    end
    if voidfall then bar:LayoutVoidfallDivider() end
    if groundSouls then
        self:LayoutGroundSoulIndicators(bar)
    else
        if bar._groundSoulIndicators then bar._groundSoulIndicators:Hide() end
        bar:UpdateTicksLayout(layoutName, data)
    end
    -- A slot cannot be removed. Rebuild only when its appearance changes,
    -- disabling the previous container so it no longer receives aura events.
    local values = {width, height, font or "", size or 0, flags or "", r, g, b, a,
        tr, tg, tb, ta, texture or "", align, template, precision, tostring(showText), mask,
        orientation, tostring(reverse), strata, level, resource, maximum, interpolation or 0}
    local layerColor = overflowColor or glowColor
    if layerColor then
        for _, channel in ipairs({"r", "g", "b", "a"}) do
            values[#values + 1] = layerColor[channel] or 1
        end
    end
    if groundSoulColor then
        values[#values + 1] = groundSoulColor.r
        values[#values + 1] = groundSoulColor.g
        values[#values + 1] = groundSoulColor.b
        values[#values + 1] = groundSoulColor.a or 1
    end
    local key = table.concat(values, ":")
    if bar._auraStackKey == key then return end
    if not self:CanBindResource(resource) then
        if not bar._auraStackWarning then
            bar._auraStackWarning = true
            print("MandingaSenseiClassResourceBar: aura bars require the client aura-binding APIs.")
        end
        return
    end

    local function createText(parent, anchor)
        local text = parent:CreateFontString(nil, "OVERLAY")
        text:SetFont(font, size, flags)
        text:SetTextColor(tr, tg, tb, ta)
        text:SetShadowColor(0, 0, 0, 0.8)
        text:SetShadowOffset(1, -1)
        text:SetJustifyH((align == "LEFT" or align == "RIGHT") and align or "CENTER")
        local x = align == "LEFT" and 4 or align == "RIGHT" and -4 or 0
        local y = align == "TOP" and 4 or align == "BOTTOM" and -4 or 0
        text:SetPoint(align, anchor, align, x, y)
        return text
    end

    local function formatStackText(current)
        local tags = bar:GetTagValues(resource, maximum, current, precision)
        return (template:gsub("%[.-%]", function(tag)
            return tags[tag] and tags[tag]() or ""
        end))
    end

    local auraID = shieldDuration and SHIELD_OF_THE_RIGHTEOUS_AURA_ID or artOfTheGlaive and ART_OF_THE_GLAIVE_AURA_ID
        or vengeanceSouls and GROUND_SOULS_AURA_ID or boneShield and 195181
        or lesserGhouls and 1254252 or resource == "COUP_DE_GRACE" and 441786 or VOID_GROUND_SOULS_AURA_ID
    local phases = rollTheBones and rollTheBonesPhases or voidfall and {
        { id = 1256301 }, { id = 1256302, value = maximum, glow = true },
    } or { { id = auraID } }
    local container
    local zeroText
    local initialized = false
    local ok, err = pcall(function()
        local formatter
        local durationText
        if showText then
            if shieldDuration then
                zeroText = "- / " .. SHIELD_OF_THE_RIGHTEOUS_MAX_TEXT
                durationText = getShieldDurationTextFormat(template, precision)
            else
                zeroText = formatStackText(0)
                if not rollTheBones then
                    local binding = getTextBinding(bar, template, resource, maximum, precision)
                    if not vengeanceSouls or binding.format ~= "" then
                        formatter = C_StringUtil.CreateNumericRuleFormatter()
                        formatter:SetBreakpoints({binding})
                    end
                end
            end
        end
        container = CreateFrame("AuraContainer", nil, bar.Frame, "CustomAuraContainerTemplate")
        container:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT")
        container:SetSize(width, height)
        container:SetFrameStrata(strata)
        container:SetFrameLevel(level)
        for index, phase in ipairs(phases) do
        container:AddAuraSlot("resourceStacks" .. index, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = { [phase.id] = true } },
            initializeFrame = function(button)
                local showGlow = voidfall and glowColor and phase.glow
                button:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT")
                button:SetSize(width, height)
                button:SetFrameStrata(strata)
                button:SetFrameLevel(showGlow and level + 1 or level)
                if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end

                local fill = CreateFrame("StatusBar", nil, button)
                fill:SetAllPoints(bar.StatusBar)
                fill:SetFrameLevel(level)
                fill:SetStatusBarTexture(texture)
                fill:SetStatusBarColor(r, g, b, a)
                fill:SetOrientation(orientation)
                fill:SetReverseFill(reverse)
                maskStackFill(fill, bar.StatusBar, mask)
                if artOfTheGlaive then
                    fill:SetMinMaxValues(0, fillMaximum)
                    fill:SetValue(0)
                end
                if shieldDuration then
                    button:SetDurationBar(fill, { direction = Enum.StatusBarTimerDirection.RemainingTime })
                elseif phase.value then
                    fill:SetMinMaxValues(0, maximum)
                    fill:SetValue(phase.value)
                else
                    button:SetApplicationBar(fill, { maxApplications = fillMaximum, interpolation = interpolation })
                end
                if showGlow then
                    createAuraGlow(button, bar.StatusBar, level + 3, glowColor)
                end

                if showText and (phase.value or formatter or durationText) then
                    local textFrame = CreateFrame("Frame", nil, button)
                    textFrame:SetAllPoints(bar.TextFrame)
                    textFrame:SetFrameLevel(math.max(bar.TextFrame:GetFrameLevel() + 2,
                        groundSouls and (bar._groundSoulIndicators.glow:GetFrameLevel() + 1)
                            or (bar.BorderFrame:GetFrameLevel() + 1)))
                    local text = createText(textFrame, textFrame)
                    if durationText then
                        button:SetDurationText(text, { textFormat = durationText })
                    elseif phase.value then
                        text:SetText(formatStackText(phase.value))
                    else
                        button:SetApplicationCount(text, { formatter = formatter })
                    end
                end
                initialized = true
            end,
        })
        end
        if initialized and overflowColor then
            addArtOfTheGlaiveLayers(container, bar.StatusBar, mask, maximum, fillMaximum, overflowColor, groundSoulColor)
        end
        -- Register aura events only after slots exist and the container is enabled.
        container:SetEnabled(true)
        container:SetUnit("player")
        container:UpdateAllAuras()
    end)
    bar._auraStackKey = key -- Do not retry a missing API every update tick.
    if not ok or not initialized then
        retire(container)
        if not bar._auraStackWarning then
            bar._auraStackWarning = true
            print("MandingaSenseiClassResourceBar: aura bars require working aura bindings. " .. tostring(err or "Aura initialization failed"))
        end
        return
    end
    retire(bar._auraStackContainer)
    bar._auraStackContainer = container
    local oldZeroLayer = bar._auraStackZeroTextLayer
    if oldZeroLayer then
        hideZeroTextLayer(oldZeroLayer)
        retire(oldZeroLayer.container)
        bar._auraStackZeroTextLayer = nil
    end
    if zeroText and zeroText ~= "" then
        local zeroOK, zeroLayer = pcall(createZeroTextLayer, bar, zeroText, size, createText, phases)
        if zeroOK then bar._auraStackZeroTextLayer = zeroLayer end
    end
    if bar._rollTheBonesGlow then
        retire(bar._rollTheBonesGlow.container)
        bar._rollTheBonesGlow.frame:Hide()
    end
    bar._rollTheBonesGlow = rollTheBones and glowColor and createRollTheBonesGlow(bar, strata, level + 3, glowColor)
    self:UpdateRollTheBonesGlow(bar)
end

function AuraStackBar:Hide(bar)
    if bar._sanguineGroundGlow then bar._sanguineGroundGlow:Hide() end
    if bar._groundSoulIndicators then bar._groundSoulIndicators:Hide() end
    if bar._auraStackContainer then bar._auraStackContainer:Hide() end
    if bar._rollTheBonesGlow then bar._rollTheBonesGlow.frame:Hide() end
    if bar._reaversGlaiveGlow then bar._reaversGlaiveGlow:Hide() end
    hideZeroTextLayer(bar._auraStackZeroTextLayer)
end

function AuraStackBar:Show(bar)
    if bar._groundSoulIndicators and bar:GetResource() == "SOUL_FRAGMENTS_GROUND" then
        bar._groundSoulIndicators:Show()
    end
    if bar._auraStackContainer then bar._auraStackContainer:Show() end
    if bar._rollTheBonesGlow then bar._rollTheBonesGlow.frame:Show() end
    local zeroLayer = bar._auraStackZeroTextLayer
    if zeroLayer and not zeroLayer.frame:IsShown() then
        zeroLayer.frame:SetIsFrameBuffer(true)
        zeroLayer.frame:Show()
        zeroLayer.container:UpdateAllAuras()
    end
end
