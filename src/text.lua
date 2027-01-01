-- Texts: reading one from the game, and keeping what is typed to one short line.
local text = {}

-- A text of the game comes as a string or as a table.
function text.read(value)
    if type(value) == "table" then value = value.value or value.source end
    return type(value) == "string" and value or nil
end

-- As much as fits. Narrow letters count as 1 and wide ones as 2.
function text.cut(line, longest)
    local width = 0
    for place, code in utf8.codes(line, true) do
        width = width + (code < 0x2000 and 1 or 2)
        if width > longest then return line:sub(1, place - 1) end
    end
    return line
end

-- One line, without spaces around it, and not longer than longest.
function text.clean(line, longest)
    local wide = "\u{3000}"
    line = line:gsub("[\0-\31\127]", "")          -- not %c: in the Japanese locale of Windows that also takes bytes out of letters
    while line:sub(1, 1) == " " or line:sub(1, 3) == wide do line = line:sub(line:sub(1, 1) == " " and 2 or 4) end
    line = text.cut(line, longest)
    while line:sub(-1) == " " or line:sub(-3) == wide do line = line:sub(1, line:sub(-1) == " " and -2 or -4) end
    return line
end

return text
