--[[
    SERVER BROWSER PROBE (read-only, 2026-12-02) - the game's server browser
    (ReplicatedStorage.__ServerBrowser) has answered page 1 with an empty
    table since the 2026-12-01 update, so fast_farm reads Roblox's own list
    instead. This finds the browser's new shape. It buys nothing, moves
    nothing and joins nothing; the one question it asks the server is the
    one fast_farm already asks (page 1).

    1. Every remote whose name speaks of servers / browsing / joining.
    2. Page 1 asked the old way, the answer written out in full.
    3. THE GAME'S OWN CALLS: from now on, every call the game makes to
       __ServerBrowser - and to CommF_ when its action names servers, a
       region, a page or a join - is written down with its exact arguments
       and its full answer. OPEN THE GAME'S SERVERS MENU (it lists servers),
       turn a page or two, change the region if it has one. That is the
       new format.
    4. The game's loaded scripts that mention ServerBrowser: the lines
       around each mention (decompiled, only the scripts that match).

    Run it in Blox Fruits with fast_farm loaded or not. Everything goes to
    the console AND to workspace/bff_sb_probe.txt (the script lines to
    bff_sb_probe_src.txt). Stop the call log: _G.BFF_SB_PROBE = false
]]
task.wait()
_G.BFF_SB_PROBE = true
local RS = game:GetService("ReplicatedStorage")
local FILE, SRC_FILE = "bff_sb_probe.txt", "bff_sb_probe_src.txt"
local lines = {}
local function out(s)
    s = tostring(s)
    table.insert(lines, os.date("%H:%M:%S") .. "  " .. s)
    print("[SB] " .. s)
    pcall(function() if writefile then writefile(FILE, table.concat(lines, "\n")) end end)
end

-- A value written out in full (4 deep, 30 keys a table, tables seen once).
local function dump(v, depth, seen)
    depth, seen = depth or 0, seen or {}
    local t = typeof(v)
    if t == "string" then return string.format("%q", #v > 120 and (v:sub(1, 120) .. "...") or v) end
    if t == "Instance" then return "<" .. v.ClassName .. " " .. v:GetFullName() .. ">" end
    if t ~= "table" then return t .. " " .. tostring(v) end
    if seen[v] then return "<seen>" end
    seen[v] = true
    if depth >= 4 then return "{...}" end
    local parts, n, total = {}, 0, 0
    for _ in pairs(v) do total += 1 end
    for k, x in pairs(v) do
        n += 1
        if n > 30 then table.insert(parts, "... " .. (total - 30) .. " more") break end
        table.insert(parts, "[" .. dump(k, depth + 1, seen) .. "] = " .. dump(x, depth + 1, seen))
    end
    return "{" .. total .. ": " .. table.concat(parts, ", ") .. "}"
end
local function dumpArgs(packed)
    local a = {}
    for i = 1, packed.n do table.insert(a, dump(packed[i])) end
    return table.concat(a, ", ")
end

-- 1. THE REMOTES
local sb = RS:FindFirstChild("__ServerBrowser")
out("__ServerBrowser: " .. (sb and (sb.ClassName .. " at " .. sb:GetFullName()) or "MISSING"))
for _, d in ipairs(game:GetDescendants()) do
    if (d:IsA("RemoteFunction") or d:IsA("RemoteEvent")) then
        local n = string.lower(d.Name)
        if string.find(n, "server") or string.find(n, "browser") or string.find(n, "join")
            or string.find(n, "teleport") or string.find(n, "region") then
            out("remote: " .. d.ClassName .. "  " .. d:GetFullName())
        end
    end
end

-- 2. PAGE 1, THE OLD WAY
if sb and sb:IsA("RemoteFunction") then
    local ok, r = pcall(function() return sb:InvokeServer(1) end)
    out("page 1 the old way, InvokeServer(1) -> " .. (ok and dump(r) or ("error: " .. tostring(r))))
end

-- 3. THE GAME'S OWN CALLS
local cf = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("CommF_")
local WORDS = { "server", "browser", "region", "page", "join", "teleport", "jobid" }
local function talksServers(packed)
    local a = packed[1]
    if type(a) ~= "string" then return false end
    local l = string.lower(a)
    for _, w in ipairs(WORDS) do if string.find(l, w, 1, true) then return true end end
    return false
end
if hookmetamethod and getnamecallmethod then
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        if _G.BFF_SB_PROBE then
            local m = getnamecallmethod()
            if (m == "InvokeServer" or m == "FireServer") and (self == sb or (self == cf and talksServers(table.pack(...)))) then
                local args = table.pack(...)
                local mine = checkcaller and checkcaller() or false
                local res = table.pack(old(self, ...))
                task.spawn(out, string.format("%s CALLED %s:%s(%s) -> %s", mine and "a SCRIPT" or "THE GAME",
                    self.Name, m, dumpArgs(args), res.n > 0 and dump(res[1]) or "nothing"))
                return table.unpack(res, 1, res.n)
            end
        end
        return old(self, ...)
    end)
    out("call log ON - now open the game's Servers menu, turn a page, change the region")
else
    out("this executor has no hookmetamethod / getnamecallmethod - no call log (parts 1, 2, 4 only)")
end

-- 4. THE GAME'S SCRIPTS THAT MENTION IT
task.spawn(function()
    local src = {}
    local function keep(s) table.insert(src, s) end
    local list = {}
    if getscripts then
        local ok, l = pcall(getscripts)
        if ok and type(l) == "table" then list = l end
    end
    if #list == 0 then
        for _, root in ipairs({ game:GetService("Players").LocalPlayer, RS, game:GetService("ReplicatedFirst") }) do
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("LocalScript") or d:IsA("ModuleScript") then table.insert(list, d) end
            end
        end
    end
    local found = 0
    for i, s in ipairs(list) do
        if i % 40 == 0 then task.wait() end
        local okB, bc = pcall(function() return getscriptbytecode and getscriptbytecode(s) end)
        if okB and type(bc) == "string" and string.find(bc, "ServerBrowser", 1, true) then
            found += 1
            local name = pcall(function() return s:GetFullName() end) and s:GetFullName() or tostring(s)
            keep("==== " .. name)
            local okD, code = pcall(function() return decompile and decompile(s) end)
            if okD and type(code) == "string" then
                local ls = string.split(code, "\n")
                for j, l in ipairs(ls) do
                    if string.find(l, "ServerBrowser", 1, true) then
                        keep(string.format("-- line %d", j))
                        for k = math.max(1, j - 25), math.min(#ls, j + 40) do keep(ls[k]) end
                    end
                end
            else
                keep("(no decompile here: " .. tostring(code) .. ")")
            end
        end
    end
    out(string.format("scripts looked at: %d, mentioning ServerBrowser: %d%s", #list, found,
        found > 0 and (" - their lines in " .. SRC_FILE) or ""))
    pcall(function() if writefile then writefile(SRC_FILE, table.concat(src, "\n")) end end)
end)
