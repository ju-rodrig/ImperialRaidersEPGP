-- Imperial Raiders EPGP – Export.lua
-- Texto para llevar los datos a la página y traerlos de vuelta.
local _, ns = ...

local HEAD = "EPGP1:"

function ns.ExportText()
    local list = {}
    for _, e in pairs(ns.data.entries) do
        list[#list + 1] = e
    end
    table.sort(list, function(a, b) return a.t < b.t or a.t == b.t and ns.EntryId(a) < ns.EntryId(b) end)
    local json = C_EncodingUtil.SerializeJSON({ guild = ns.demo and "TEST DATA" or ns.guildName, night = ns.Night(), version = ns.version, entries = list })
    return HEAD .. C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(json, Enum.CompressionMethod.Deflate, Enum.CompressionLevel.OptimizeForSize))
end

-- Devuelve cuántos cambios nuevos trae, o nil si el texto no sirve.
function ns.ImportText(text)
    text = strtrim(text or "")
    if text:sub(1, #HEAD) ~= HEAD then
        return nil
    end
    local ok, data = pcall(function()
        return C_EncodingUtil.DeserializeJSON(C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(text:sub(#HEAD + 1)), Enum.CompressionMethod.Deflate))
    end)
    if not ok or type(data) ~= "table" or type(data.entries) ~= "table" or data.guild ~= ns.guildName then
        return nil
    end
    local new = 0
    for _, e in ipairs(data.entries) do
        if ns.ValidEntry(e) and ns.Store(e) then
            new = new + 1
        end
    end
    ns.Changed()
    if new > 0 then
        ns.AskForHistory(true)
    end
    return new
end
