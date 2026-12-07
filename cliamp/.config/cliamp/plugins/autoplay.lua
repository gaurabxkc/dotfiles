-- autoplay.lua — Spotify-style endless playback for cliamp.
--
-- cliamp has no equivalent of Spotify's autoplay, and it cannot gain one the
-- obvious way: /v1/recommendations and /v1/artists/{id}/related-artists are
-- both removed for Developer apps registered after 2024-11-27, which this
-- config's client_id is (404 and 403 respectively, verified).
--
-- So similarity comes from Last.fm's track.getSimilar, which is free and
-- needs no OAuth, and the audio still comes from Spotify: each suggestion is
-- resolved to a track id through /v1/search (which DOES work on this app) and
-- queued as a spotify:track: URI.
--
-- Queueing goes through `cliamp queue <uri>`, not cliamp.queue.add(). The Lua
-- API routes through resolve.Args (ui/model/plugin_queue.go), which only
-- understands local files, directories and http(s) playlist/yt-dlp URLs — a
-- spotify: URI falls through filepath.Glob to CollectAudioFiles and resolves
-- to zero tracks, silently. The CLI takes the IPC provider path instead,
-- which does resolve them. Verified both ways.
--
-- Queued tracks carry real title/artist (see enqueue below), so track.change
-- can seed the next round directly. Every queued id is still recorded in the
-- plugin store against its artist/title as a fallback, which also covers
-- entries queued by older versions that show only the bare URI.
--
-- Config, in ~/.config/cliamp/config.toml:
--
--   [plugins.autoplay]
--   api_key = "..."   # https://www.last.fm/api/account/create
--   keep    = "5"     # top up when fewer than this many tracks remain
--   add     = "10"    # how many to append per top-up
--   enabled = "true"
--
-- Ctrl+A toggles at runtime. Logs go to ~/.config/cliamp/plugins.log.

local p = plugin.register({
    name        = "autoplay",
    type        = "hook",
    version     = "1.4.0",
    description = "Endless similar-track playback via Last.fm, streamed from Spotify",
    permissions = { "control", "keymap", "exec" },
})

-- p:config(key) returns a single string (or nil) — it is not a table getter.
local API_KEY = p:config("api_key") or ""
local KEEP    = tonumber(p:config("keep") or "5") or 5
local ADD     = tonumber(p:config("add") or "10") or 10
local enabled = (p:config("enabled") or "true") ~= "false"

local HOME   = os.getenv("HOME") or ""
local CREDS  = HOME .. "/.config/cliamp/spotify_credentials.json"
local CONFIG = HOME .. "/.config/cliamp/config.toml"

local busy = false

cliamp.log.info("autoplay: loaded (keep=" .. KEEP .. " add=" .. ADD ..
    " key=" .. (API_KEY ~= "" and "set" or "MISSING") .. ")")

-- ── helpers ──────────────────────────────────────────────────────────────

local function urlencode(s)
    s = tostring(s or ""):gsub("\n", "\r\n")
    return (s:gsub("([^%w%-%_%.%~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

-- Last.fm matches a single artist; cliamp reports joined credits such as
-- "Farhan Khan, Mr. Doss", which match nothing. Use the first name only.
local function first_artist(a)
    a = tostring(a or "")
    local head = a:match("^(.-)%s*[,;&]") or a:match("^(.-)%s+feat%.") or a
    return (head:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function key_of(artist, title)
    return tostring(artist or ""):lower() .. "\t" .. tostring(title or ""):lower()
end

local function store_get(k, dflt)
    local v = cliamp.store.get(k)
    if v == nil then return dflt end
    return v
end

-- Bounded set of everything played or queued, so suggestions don't repeat.
local function mark_seen(artist, title)
    local seen = store_get("seen", {})
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    if n > 500 then seen = {} end
    seen[key_of(artist, title)] = true
    cliamp.store.set("seen", seen)
end

local function is_seen(artist, title)
    return store_get("seen", {})[key_of(artist, title)] == true
end

-- id -> "artist\ttitle" for tracks this plugin queued, so a URI-titled track
-- can still seed the next round.
local function remember(id, artist, title)
    local meta = store_get("meta", {})
    local n = 0
    for _ in pairs(meta) do n = n + 1 end
    if n > 500 then meta = {} end
    meta[id] = artist .. "\t" .. title
    cliamp.store.set("meta", meta)
end

local function recall(id)
    local v = store_get("meta", {})[id]
    if not v then return nil end
    local a, t = v:match("^(.-)\t(.*)$")
    return a, t
end

-- ── Spotify token ────────────────────────────────────────────────────────

local function client_id()
    local toml = cliamp.fs.read(CONFIG)
    return toml and toml:match('client_id%s*=%s*"([^"]+)"') or nil
end

local function access_token()
    local tok = cliamp.store.get("token")
    if tok and os.time() < (cliamp.store.get("token_expires") or 0) then
        return tok
    end

    local raw = cliamp.fs.read(CREDS)
    if not raw then
        cliamp.log.warn("autoplay: cannot read " .. CREDS)
        return nil
    end
    local ok, creds = pcall(cliamp.json.decode, raw)
    if not ok or not creds or not creds.refresh_token then
        cliamp.log.warn("autoplay: no refresh_token in credentials")
        return nil
    end
    local cid = client_id()
    if not cid then
        cliamp.log.warn("autoplay: no client_id in config.toml")
        return nil
    end

    local body, status = cliamp.http.post("https://accounts.spotify.com/api/token", {
        headers = { ["Content-Type"] = "application/x-www-form-urlencoded" },
        body = "grant_type=refresh_token&refresh_token=" .. urlencode(creds.refresh_token)
            .. "&client_id=" .. urlencode(cid),
    })
    if status ~= 200 or not body then
        cliamp.log.warn("autoplay: token refresh failed (" .. tostring(status) .. ")")
        return nil
    end
    local okd, t = pcall(cliamp.json.decode, body)
    if not okd or not t or not t.access_token then
        cliamp.log.warn("autoplay: malformed token response")
        return nil
    end

    cliamp.store.set("token", t.access_token)
    cliamp.store.set("token_expires", os.time() + (tonumber(t.expires_in) or 3600) - 60)
    return t.access_token
end

-- ── Last.fm ──────────────────────────────────────────────────────────────

local function similar(artist, title, limit)
    local url = "https://ws.audioscrobbler.com/2.0/"
        .. "?method=track.getsimilar&format=json&autocorrect=1"
        .. "&artist=" .. urlencode(artist)
        .. "&track="  .. urlencode(title)
        .. "&limit="  .. tostring(limit)
        .. "&api_key=" .. urlencode(API_KEY)

    local body, status = cliamp.http.get(url)
    if status ~= 200 or not body then
        cliamp.log.warn("autoplay: last.fm HTTP " .. tostring(status))
        return {}
    end
    local ok, d = pcall(cliamp.json.decode, body)
    if not ok or not d then return {} end
    if d.error then
        cliamp.log.warn("autoplay: last.fm error " .. tostring(d.error) .. " " .. tostring(d.message))
        return {}
    end
    local list = d.similartracks and d.similartracks.track
    if not list then return {} end
    if list.name then list = { list } end

    local out = {}
    for _, t in ipairs(list) do
        local a = t.artist and t.artist.name
        if a and t.name then out[#out + 1] = { artist = a, title = t.name } end
    end
    return out
end

-- Regional and long-tail tracks often have no track.getSimilar data at all
-- (your "Farhan Khan, Mr. Doss — Resham" returned 0). Fall back to similar
-- artists, then take each one's top tracks.
local function similar_by_artist(artist, limit)
    local function call(method, extra)
        local url = "https://ws.audioscrobbler.com/2.0/?method=" .. method
            .. "&format=json&autocorrect=1&artist=" .. urlencode(artist)
            .. (extra or "") .. "&api_key=" .. urlencode(API_KEY)
        local body, status = cliamp.http.get(url)
        if status ~= 200 or not body then return nil end
        local ok, d = pcall(cliamp.json.decode, body)
        return ok and d or nil
    end

    local d = call("artist.getsimilar", "&limit=6")
    local artists = {}
    local al = d and d.similarartists and d.similarartists.artist
    if al then
        if al.name then al = { al } end
        for _, a in ipairs(al) do
            if a.name then artists[#artists + 1] = a.name end
        end
    end
    -- Nothing similar? At least draw more from the same artist.
    if #artists == 0 then artists = { artist } end

    local out = {}
    for _, a in ipairs(artists) do
        if #out >= limit then break end
        local saved = artist
        artist = a
        local td = call("artist.gettoptracks", "&limit=4")
        artist = saved
        local tl = td and td.toptracks and td.toptracks.track
        if tl then
            if tl.name then tl = { tl } end
            for _, t in ipairs(tl) do
                if t.name then out[#out + 1] = { artist = a, title = t.name } end
            end
        end
    end
    return out
end

-- ── Spotify resolution ───────────────────────────────────────────────────

local function resolve(token, artist, title)
    local q = 'artist:"' .. artist .. '" track:"' .. title .. '"'
    local body, status = cliamp.http.get(
        "https://api.spotify.com/v1/search?type=track&limit=1&market=from_token&q=" .. urlencode(q),
        { headers = { Authorization = "Bearer " .. token } })
    if status ~= 200 or not body then return nil end
    local ok, d = pcall(cliamp.json.decode, body)
    if not ok or not d or not d.tracks or not d.tracks.items then return nil end
    local it = d.tracks.items[1]
    if not it or not it.id then return nil end
    local name = it.name
    local who  = it.artists and it.artists[1] and it.artists[1].name
    return it.id, name, who
end

-- ── queueing ─────────────────────────────────────────────────────────────

-- cliamp.queue.add() cannot queue Spotify URIs (see header). Shell out to the
-- CLI, which reaches the running player over IPC. One process at a time: the
-- exec allowlist caps a plugin at 4, and each call is a fast IPC round trip.
-- `cliamp queue <uri>` appends but takes only a path, so the queue shows the
-- bare URI as the title. The v2 IPC op track.queue accepts a whole track
-- object and keeps title/artist. It inserts as play-next rather than at the
-- very end, which is immaterial here: a top-up only fires when the queue is
-- nearly drained anyway.
local function enqueue(id, title, artist)
    local params = cliamp.json.encode({
        track = {
            path   = "spotify:track:" .. id,
            title  = title or ("spotify:track:" .. id),
            artist = artist or "",
        },
    })
    local handle, err = cliamp.exec.run("cliamp",
        { "remote", "call", "track.queue", "--wait", "--params", params }, {
        timeout = 30,
    })
    if not handle then
        cliamp.log.error("autoplay: exec failed: " .. tostring(err)
            .. " (needs allowed_binaries = \"cliamp\" under [plugins])")
        return false
    end
    -- Wait it out; we are inside an untimed timer callback.
    for _ = 1, 100 do
        if not handle:alive() then break end
        cliamp.sleep(0.1)
    end
    return true
end

-- ── top-up ───────────────────────────────────────────────────────────────

local function top_up(artist, title)
    if not enabled or busy then return end
    if API_KEY == "" then return end
    if not artist or artist == "" or not title or title == "" then
        cliamp.log.warn("autoplay: no seed track available; skipping")
        return
    end

    busy = true
    artist = first_artist(artist)
    cliamp.log.info("autoplay: seeding from " .. artist .. " — " .. title)

    local token = access_token()
    if not token then
        cliamp.message("Autoplay: Spotify auth failed", 4)
        busy = false
        return
    end

    -- Over-fetch: many suggestions won't resolve on Spotify or were played.
    local cands = similar(artist, title, ADD * 3)
    cliamp.log.info("autoplay: last.fm returned " .. #cands .. " candidates")
    if #cands == 0 then
        cliamp.log.info("autoplay: no track similarity; falling back to similar artists")
        cands = similar_by_artist(artist, ADD * 2)
        cliamp.log.info("autoplay: artist fallback returned " .. #cands .. " candidates")
    end
    if #cands == 0 then
        cliamp.message("Autoplay: no similar tracks found", 4)
        busy = false
        return
    end

    local added, tried, failed = 0, 0, 0
    for _, c in ipairs(cands) do
        if added >= ADD then break end
        if not is_seen(c.artist, c.title) then
            tried = tried + 1
            local ok, id, sname, sartist = pcall(resolve, token, c.artist, c.title)
            if not ok then
                failed = failed + 1
                if failed <= 2 then
                    cliamp.log.error("autoplay: resolve failed for "
                        .. tostring(c.artist) .. " — " .. tostring(c.title)
                        .. ": " .. tostring(id))
                end
            elseif id then
                local okq, qerr = pcall(enqueue, id, sname or c.title, sartist or c.artist)
                if not okq or qerr == false then
                    failed = failed + 1
                    if failed <= 2 then
                        cliamp.log.error("autoplay: queue.add failed: " .. tostring(qerr))
                    end
                else
                    remember(id, sartist or c.artist, sname or c.title)
                    mark_seen(c.artist, c.title)
                    added = added + 1
                end
            end
        end
    end
    cliamp.log.info("autoplay: loop done — tried=" .. tried
        .. " added=" .. added .. " failed=" .. failed)

    if added > 0 then
        cliamp.message("Autoplay: queued " .. added .. " similar", 3)
        cliamp.log.info("autoplay: appended " .. added .. " tracks")
    else
        cliamp.message("Autoplay: nothing new to queue", 3)
        cliamp.log.info("autoplay: 0 added (all seen or unresolvable)")
    end
    busy = false
end

-- Work out what to seed from. A track this plugin queued has the bare URI as
-- its title and no artist, so fall back to what we recorded when queueing it.
local function seed_from(t)
    local artist = t and t.artist or ""
    local title  = t and t.title or ""
    local path   = (t and t.path) or title or ""

    local id = tostring(path):match("^spotify:track:(%w+)$")
    if id then
        local a, ti = recall(id)
        if a then return a, ti end
    end
    if artist ~= "" and title ~= "" and not tostring(title):match("^spotify:") then
        return artist, title
    end
    -- Last resort: whatever seeded the previous round.
    local last = store_get("last_seed", nil)
    if last then
        local a, ti = tostring(last):match("^(.-)\t(.*)$")
        if a and a ~= "" then return a, ti end
    end
    return nil, nil
end

local function remaining()
    local count = cliamp.queue.count() or 0
    local cur   = cliamp.queue.current() or 0
    return count - cur - 1
end

-- ── wiring ───────────────────────────────────────────────────────────────

-- Event callbacks are hard-killed after 5 seconds (hookTimeout in
-- luaplugin/hooks.go). A top-up is a token refresh plus a Last.fm call plus
-- up to ADD Spotify lookups, which is far more than that. Timer callbacks
-- have no deadline, so every hook below only schedules and returns at once.
local function schedule(artist, title)
    if not enabled or busy or API_KEY == "" then return end
    if not artist or artist == "" then return end
    cliamp.timer.after(0.1, function()
        local ok, err = pcall(top_up, artist, title)
        if not ok then
            busy = false
            cliamp.log.error("autoplay: top_up failed: " .. tostring(err))
        end
    end)
end

p:on("track.change", function(t)
    if not enabled then return end
    local artist, title = seed_from(t)
    if artist then
        cliamp.store.set("last_seed", artist .. "\t" .. title)
        mark_seen(artist, title)
    end
    if remaining() < KEEP then
        schedule(artist, title)
    end
end)

p:on("queue.change", function(q)
    if not enabled then return end
    local count = tonumber(q and q.count) or 0
    local index = tonumber(q and q.index) or 0
    if count > 0 and (count - index - 1) < KEEP then
        local artist, title = seed_from(nil)
        if artist then schedule(artist, title) end
    end
end)

p:bind("ctrl+a", "Toggle autoplay", function()
    enabled = not enabled
    cliamp.message("Autoplay " .. (enabled and "on" or "off"), 3)
    cliamp.log.info("autoplay: toggled " .. tostring(enabled))
    if enabled then
        local artist, title = seed_from(nil)
        schedule(artist, title)
    end
end)

p:on("app.start", function()
    cliamp.log.info("autoplay: app.start received")
    if API_KEY == "" then
        cliamp.log.warn("autoplay: no api_key in [plugins.autoplay]; idle")
    end
end)

-- Manual trigger, for debugging without waiting for the queue to run low:
--   cliamp plugins call autoplay test ["Artist" "Title"]
-- Commands need no permission and get a 5-minute budget, unlike the 5s hooks.
p:command("test", function(args)
    local a = args and args[1]
    local t = args and args[2]
    if not a then
        local last = store_get("last_seed", nil)
        if last then a, t = tostring(last):match("^(.-)\t(.*)$") end
    end
    if not a or a == "" then return "no seed: play something first, or pass artist and title" end
    busy = false
    local ok, err = pcall(top_up, a, t)
    if not ok then
        busy = false
        return "top_up error: " .. tostring(err)
    end
    return "done — see ~/.config/cliamp/plugins.log; queue count now "
        .. tostring(cliamp.queue.count())
end)
