-- Writes a line to the log, but the same one only once.
local tell, told = {}, {}

function tell.once(key, line)
    if told[key] then return end
    told[key] = true
    infinifusion.log(line)
end

function tell.try(fn, ...)
    local ok, got = pcall(fn, ...)
    if ok then return got end
    tell.once("error " .. tostring(got), "error: " .. tostring(got))
end

return tell
