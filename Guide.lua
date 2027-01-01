-- Imperial Raiders EPGP – Guide.lua
-- Clic en un jefe: abre su página en la guía de aventuras del juego.
local _, ns = ...
local L = ns.L

local found = {} -- [número del combate o nombre] = { raid, jefe } en la guía

-- El addon guarda el número del combate; la guía usa otro, pero trae los dos. Busca desde la expansión más nueva.
local function find(enc, name)
    local key = enc or name
    if found[key] then
        return found[key]
    end
    local before, byName = EJ_GetCurrentTier(), nil
    for tier = EJ_GetNumTiers(), 1, -1 do
        EJ_SelectTier(tier)
        local n = 1
        local raid = EJ_GetInstanceByIndex(n, true)
        while raid and not found[key] do
            EJ_SelectInstance(raid)
            local i = 1
            local title, _, id = EJ_GetEncounterInfoByIndex(i)
            while id do
                if enc and select(7, EJ_GetEncounterInfo(id)) == enc then
                    found[key] = { raid, id }
                    break
                elseif title == name then
                    byName = byName or { raid, id }
                end
                i = i + 1
                title, _, id = EJ_GetEncounterInfoByIndex(i)
            end
            n = n + 1
            raid = EJ_GetInstanceByIndex(n, true)
        end
        if found[key] or byName then
            break
        end
    end
    if before then
        EJ_SelectTier(before)
    end
    found[key] = found[key] or byName
    return found[key]
end

-- Jefes de las raids de la temporada, según la guía: { enc, name }. Los jefes del mundo no tienen dificultad y no van.
local bosses
function ns.RaidBosses()
    if ns.demo then
        local list, seen = {}, {}
        for _, raid in pairs(ns.state.raids) do
            for _, one in ipairs(raid.bosses) do
                if not seen[one.e.enc] then
                    seen[one.e.enc] = true
                    list[#list + 1] = { enc = one.e.enc, name = one.e.name }
                end
            end
        end
        table.sort(list, function(a, b) return a.enc < b.enc end)
        return list
    elseif bosses then
        return bosses
    end
    local before, list = EJ_GetCurrentTier(), {}
    EJ_SelectTier(EJ_GetNumTiers())
    local n = 1
    local raid = EJ_GetInstanceByIndex(n, true)
    while raid do
        if select(9, EJ_GetInstanceInfo(raid)) ~= false then
            EJ_SelectInstance(raid)
            local i = 1
            local name, _, id = EJ_GetEncounterInfoByIndex(i)
            while id do
                local enc = select(7, EJ_GetEncounterInfo(id))
                if enc then
                    list[#list + 1] = { enc = enc, name = name }
                end
                i = i + 1
                name, _, id = EJ_GetEncounterInfoByIndex(i)
            end
        end
        n = n + 1
        raid = EJ_GetInstanceByIndex(n, true)
    end
    if before then
        EJ_SelectTier(before)
    end
    bosses = #list > 0 and list or nil -- la guía puede tardar en cargar: se vuelve a leer
    return list
end

local hooked = false
function ns.OpenGuide(enc, name, difficulty)
    if InCombatLockdown() then
        ns.Print(L("The Adventure Guide cannot be opened in combat."))
        return
    elseif not AdventureGuideUtil.IsAvailable() or not EncounterJournal_LoadUI() then
        ns.Print(L("The Adventure Guide is not available."))
        return
    end
    local boss = find(enc, name)
    if not boss then
        ns.Print(L("%s is not in the Adventure Guide.", name or "?"))
        return
    end
    EncounterJournal_OpenJournal(difficulty, boss[1], boss[2])
    local model = EncounterJournal.encounter.info.modelTab -- directo al modelo del jefe
    if model:IsEnabled() then
        model:Click()
    end
    if not hooked then
        hooked = true
        EncounterJournal:HookScript("OnHide", function() ns.LowerWindow(false) end)
    end
    ns.LowerWindow(true) -- la ventana del addon va por encima y taparía la guía
    EncounterJournal:Raise()
end
