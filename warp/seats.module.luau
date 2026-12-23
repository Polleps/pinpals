-- Who sits where. P1 is leftmost on the couch, P2 rightmost. Under
-- Splitscreen Club the seats carry the lobby's names, colours and buttons.
local M = {}

-- Local play names people "Player 1" and bots "Bot 1".
local function hosted(p)
    local name = p and p.name or ""
    return name~="" and not string.match(name,"^Player %d+$") and not string.match(name,"^Bot %d+$")
end

function M.label(seat)
    local p = players.by_couch()[seat]
    if not hosted(p) then return "P"..seat end
    local name = p.name
    if utf8.len(name) and utf8.len(name)>10 then
        name = string.sub(name,1,utf8.offset(name,10)-1).."…"
    end
    return string.upper(name)
end

function M.color(seat,fallback)
    local p = players.by_couch()[seat]
    return hosted(p) and p.color or fallback
end

-- The player's own key, the button on a pad, or the standalone controls.
function M.key(seat,button,standalone)
    local p = players.by_couch()[seat]
    if not hosted(p) or p.bot then return standalone end
    return hud.key(p.id,button) or button
end

return M
