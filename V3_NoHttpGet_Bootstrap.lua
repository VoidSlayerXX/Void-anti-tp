-- VOID HUB V3: direct-paste HTTP bootstrap (R4).
-- Paste this entire source into the executor. Do not wrap this in game:HttpGet.
-- Avoids Xeno's HttpGet shim at entry, and keeps the existing V3 branch unchanged.
local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/Share-script-V3.lua"
print("[VOID HUB V3 R4] Starting direct HTTP bootstrap")

local env = _G
if type(getgenv) == "function" then
    local ok, candidate = pcall(getgenv)
    if ok and type(candidate) == "table" then env = candidate end
end

local methods, seen = {}, {}
local function add(name, fn)
    if type(fn) == "function" and not seen[fn] then
        seen[fn] = true
        methods[#methods + 1] = {name = name, call = fn}
    end
end

add("request (executor env)", env.request)
add("http_request (executor env)", env.http_request)
if type(env.syn) == "table" then add("syn.request", env.syn.request) end
if type(env.http) == "table" then add("http.request", env.http.request) end
add("request (global)", request)
add("http_request (global)", http_request)
if type(syn) == "table" then add("syn.request (global)", syn.request) end
if type(http) == "table" then add("http.request (global)", http.request) end

if #methods == 0 then
    warn("[VOID HUB V3 R4] No supported request API found. This executor cannot download V3 by this method.")
    return
end

local source, used
for _, method in ipairs(methods) do
    local ok, result = pcall(method.call, {Url = url, Method = "GET"})
    if ok and type(result) == "table" then
        local code = tonumber(result.StatusCode or result.Status)
        local body = result.Body or result.body
        if (not code or code >= 200 and code < 300)
            and type(body) == "string" and #body > 200 then
            source, used = body, method.name
            break
        end
        warn("[VOID HUB V3 R4] " .. method.name .. " returned status "
            .. tostring(code) .. ", body type " .. type(body))
    else
        warn("[VOID HUB V3 R4] " .. method.name .. " failed: " .. tostring(result))
    end
end

if not source then
    warn("[VOID HUB V3 R4] Xeno/request HTTP is failing before the hub launches. This cannot be fixed inside V3; update or repair the executor's HTTP support.")
    return
end

print("[VOID HUB V3 R4] Downloaded " .. #source .. " bytes via " .. used)
if type(loadstring) ~= "function" then
    warn("[VOID HUB V3 R4] This executor does not expose loadstring.")
    return
end
local okCompile, runner, compileError = pcall(loadstring, source)
if not okCompile or type(runner) ~= "function" then
    warn("[VOID HUB V3 R4] Compile failed: " .. tostring(compileError or runner))
    return
end

local okRun, result = pcall(runner)
if not okRun then
    warn("[VOID HUB V3 R4] V3 core failed after download: " .. tostring(result))
    return
end
print("[VOID HUB V3 R4] Loader finished")
return result
