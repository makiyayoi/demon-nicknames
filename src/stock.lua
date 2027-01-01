-- The demons of the party. The party has one of a kind at most.
local party = smtvv.party_data
local stock = {}

-- Two lists of { index =, kind =, number =, level =, guest = }: those in the three battle places, and the others, each in the order of the game.
-- The game's order of the stock has the ones in the battle places too. The number stays with a demon when the places change.
function stock.all()
    local active, rest, taken = {}, {}, {}
    local function add(out, index)
        if index >= 0 and index <= 29 and not taken[index] then
            taken[index] = true
            local data = party.GetNkmData(index)
            if data.m_Id > 0 and data.m_Id < 65535 then out[#out + 1] = { index = index, kind = data.m_Id, number = data.m_GlobalEntryId, level = data.m_Level, guest = party.IsGuest(index) } end
        end
    end
    local order, known = party.GetNkmEntryListArray(), {}
    for _, index in ipairs(order) do known[index] = true end
    for _, index in ipairs(party.GetBtlNkmIndexArray()) do if known[index] then add(active, index) end end      -- never reads an empty place
    for _, index in ipairs(order) do add(rest, index) end
    return active, rest
end

-- The demon of a kind, or nil. A wrong place would crash the game.
function stock.find(kind)
    local index = party.GetNkmIndexByDevilID(kind)
    if type(index) ~= "number" or index < 0 or index > 29 then return end
    local data = party.GetNkmData(index)
    if data.m_Id == kind then return { index = index, kind = kind, number = data.m_GlobalEntryId, level = data.m_Level, guest = party.IsGuest(index) } end
end

return stock
