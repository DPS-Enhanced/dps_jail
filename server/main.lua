-- dps_jail, server side.
--
-- The server keeps the sentence. It holds three rules:
--
--   1. Nobody is jailed or released from a player's game. Only a server script can do either,
--      through the two exports. There is no net event for it.
--   2. The clock is the server's. A prisoner's game is never asked how long is left.
--   3. Nobody walks out. The server measures where each prisoner is and puts back anyone who
--      has got outside. There is no "I escaped" event to fake.
--
-- A sentence counts down only while the prisoner is in the city. It is saved with the
-- character, so logging out pauses it and a restart does not lose it.
--
-- Built on qbx_prison by the Qbox Project. Its two call names are kept, so police hands a
-- prisoner over with no change.

local config = Config

---@class Sentence
---@field left number seconds still to serve
---@field cid string the character serving it

---@type table<integer, Sentence> source -> sentence
local serving = {}
local nextCell = 0

-- ---------------------------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------------------------

---@param kind string
---@param data table
local function report(kind, data)
    if GetResourceState('dps_core') ~= 'started' then return end
    pcall(function()
        exports.dps_core:Report('jail.' .. kind, data)
    end)
end

---@param src integer
---@param text string
---@param kind 'inform' | 'success' | 'error'
local function tell(src, text, kind)
    exports.qbx_core:Notify(src, text, kind)
end

---Moves a player. The server sets the place. The player's game only fades the screen.
---@param src integer
---@param where vector4
local function move(src, where)
    TriggerClientEvent('dps_jail:client:fade', src)
    SetTimeout(700, function()
        local ped = GetPlayerPed(src)
        if not ped or ped == 0 then return end
        SetEntityCoords(ped, where.x, where.y, where.z, false, false, false, false)
        SetEntityHeading(ped, where.w)
    end)
end

---Whether this character already has belongings held by the inventory. The inventory keeps
---them in the database under the citizen ID, so they outlast a restart.
---@param citizenId string
---@return boolean stored true also when it cannot be checked, so nothing is ever overwritten
local function hasStoredBelongings(citizenId)
    local ok, found = pcall(function()
        return exports.oxmysql:scalar_async('SELECT 1 FROM ox_inventory WHERE name = ? LIMIT 1', { citizenId })
    end)
    return not ok or found ~= nil
end

---@return vector4 cell
local function aCell()
    nextCell = nextCell % #config.cells + 1
    return config.cells[nextCell]
end

---Writes how long is left to the character, in whole minutes, so it is saved with them.
---@param src integer
---@param seconds number
local function save(src, seconds)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end
    player.Functions.SetMetaData('injail', seconds > 0 and math.max(1, math.ceil(seconds / 60)) or 0)
    -- For a screen to show, later. The server's own count is what decides.
    Player(src).state:set('dps_jail:left', seconds > 0 and math.ceil(seconds) or nil, true)
end

-- ---------------------------------------------------------------------------------------------
-- In and out
-- ---------------------------------------------------------------------------------------------

---Puts a player in jail. For a server script that has already checked who is asking: this is
---the trusted path, and what goes in is believed.
---@param src integer the player to jail
---@param minutes number how long. Cut to the longest sentence allowed.
---@param by string? the citizen ID of the officer, for the record
---@return boolean jailed
local function jailPlayer(src, minutes, by)
    src, minutes = tonumber(src), tonumber(minutes)
    if not src or not minutes or minutes ~= minutes or minutes < 1 then return false end

    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false end

    minutes = math.min(math.floor(minutes), config.maxMinutes)

    local already = serving[src]
    serving[src] = { left = minutes * 60, cid = player.PlayerData.citizenid }
    save(src, minutes * 60)

    -- A prisoner who is sentenced again while already inside gets a new clock and nothing else:
    -- their things were taken the first time. Taking them twice would write an empty bag over
    -- the stored one, so the store itself is checked, not only this script's memory.
    --
    -- No money is handed out here. New cash on every jailing could be farmed by an officer and
    -- a friend.
    if config.takeItems and not already and not hasStoredBelongings(player.PlayerData.citizenid) then
        pcall(function() exports.ox_inventory:ConfiscateInventory(src) end)
        tell(src, locale('items_taken'), 'inform')
    end

    move(src, aCell())
    tell(src, locale('jailed_for', minutes), 'error')

    report('entered', { citizen = player.PlayerData.citizenid, minutes = minutes, officer = by })
    return true
end

exports('JailPlayer', jailPlayer)

---Lets a player out. For a server script that has already checked who is asking.
---@param src integer
---@param early boolean? true when it was not the clock that released them
---@return boolean released
local function releasePlayer(src, early)
    src = tonumber(src)
    if not src then return false end

    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false end

    local wasServing = serving[src] ~= nil or (player.PlayerData.metadata.injail or 0) > 0
    if not wasServing then return false end

    serving[src] = nil
    save(src, 0)

    if config.takeItems then
        pcall(function() exports.ox_inventory:ReturnInventory(src) end)
        tell(src, locale('items_back'), 'inform')
    end

    move(src, config.release)
    tell(src, locale('released'), 'success')

    report('released', { citizen = player.PlayerData.citizenid, early = early and true or false })
    return true
end

exports('ReleasePlayer', function(src)
    return releasePlayer(src, true)
end)

---How long a player still has to serve.
---@param src integer
---@return integer seconds 0 when they are not in jail
exports('TimeLeft', function(src)
    local sentence = serving[tonumber(src) or -1]
    return sentence and math.ceil(sentence.left) or 0
end)

-- ---------------------------------------------------------------------------------------------
-- Coming back: a character saved in jail carries on where they left off
-- ---------------------------------------------------------------------------------------------

---@param src integer
local function resume(src)
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local minutes = tonumber(player.PlayerData.metadata.injail) or 0
    if minutes < 1 then
        serving[src] = nil
        Player(src).state:set('dps_jail:left', nil, true)
        return
    end

    serving[src] = { left = math.min(minutes, config.maxMinutes) * 60, cid = player.PlayerData.citizenid }
    save(src, serving[src].left)

    -- Give their game a moment to finish loading the character before moving them.
    SetTimeout(4000, function()
        if not serving[src] or not GetPlayerName(src) then return end
        move(src, aCell())
        tell(src, locale('still_serving', math.ceil(serving[src].left / 60)), 'error')
    end)
end

RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
    resume(source)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    serving[src] = nil
end)

AddEventHandler('playerDropped', function()
    serving[source] = nil
end)

-- This script was restarted with players online: pick their sentences up again.
CreateThread(function()
    Wait(2000)
    for _, id in ipairs(GetPlayers()) do
        resume(tonumber(id) --[[@as integer]])
    end
end)

-- ---------------------------------------------------------------------------------------------
-- The clock, and the fence
-- ---------------------------------------------------------------------------------------------

---A prisoner was found outside the fence. THE ONE PLACE that decides what happens then.
---
---Today they are put back. A break-out is planned: when it is built it changes this function
---and nothing else, for example to raise a call to police and let them run.
---@param src integer
---@param sentence Sentence
local function foundOutside(src, sentence)
    move(src, aCell())
    tell(src, locale('put_back'), 'error')
    report('put_back', { citizen = sentence.cid })
end

CreateThread(function()
    local sinceSave, sinceFence = 0, 0

    while true do
        Wait(1000)
        sinceSave += 1
        sinceFence += 1

        for src, sentence in pairs(serving) do
            if not GetPlayerName(src) then
                serving[src] = nil
            else
                sentence.left -= 1

                if sentence.left <= 0 then
                    releasePlayer(src, false)
                elseif sinceSave >= 30 then
                    save(src, sentence.left)
                end
            end
        end

        if sinceSave >= 30 then sinceSave = 0 end

        -- The fence. The server measures it. Nobody reports their own escape.
        if sinceFence >= config.fenceEvery then
            sinceFence = 0

            for src, sentence in pairs(serving) do
                local ped = GetPlayerPed(src)
                if ped and ped ~= 0 and #(GetEntityCoords(ped) - config.centre) > config.radius then
                    foundOutside(src, sentence)
                end
            end
        end
    end
end)

print(('^2[dps_jail]^7 v%s ready: %d cell point%s, longest sentence %d minutes'):format(
    GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '?',
    #config.cells, #config.cells == 1 and '' or 's', config.maxMinutes))
