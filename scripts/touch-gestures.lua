-- touch-gestures 1.1.0 (mpv-touch-gestures by christoph-heinrich) + Y900 Dux patch
-- https://github.com/christoph-heinrich/mpv-touch-gestures
--
-- Local changes for the Y900 tablet:
--  * left third vertical drag adjusts the internal panel brightness through Dux
--    (`dms brightness get` / `dms ipc call brightness set`), serialized and
--    throttled to 50 ms, with Dux success-line verification.
--  * right third vertical drag adjusts mpv volume.
--  * middle third vertical drag: down = fullscreen, up = exit fullscreen
--    (with live HUD preview once the drag threshold is crossed).
--  * horizontal drag seeks by default (configurable to playlist), using the
--    damped adaptive curve from Video Touch Enhancer · Dux: full-screen span
--    is decoupled from duration (~90 s), norm^gamma, clamped by the clip's
--    floor/ceil fractions; preview seeks are throttled to 50 ms (keyframes)
--    and the final exact seek happens on release.
--  * OSD feedback is delegated to dux_ui.lua (Dux styled HUD).

local options = require('mp.options')
local msg = require('mp.msg')
local utils = require('mp.utils')

local opts = {
    horizontal_drag = 'seek',
    seek_mode = 'adaptive',
    seek_full_span = 90,
    seek_damping = 1.5,
    seek_span_floor_frac = 0.03,
    seek_span_ceil_frac = 0.5,
    proportional_seek = true,
    seek_scale = 1,
    brightness_device = 'backlight:ktz8866-backlight',
    brightness_range = 3,
    brightness_min = 5,
    brightness_max = 100,
    brightness_throttle_ms = 50,
    fullscreen_drag_distance = 60,
}
options.read_options(opts, 'touch-gestures')

if opts.horizontal_drag ~= 'playlist' and opts.horizontal_drag ~= 'seek' then
    msg.error('The option "horizontal_drag" supports the values "playlist" and "seek"')
end
if opts.seek_mode ~= 'adaptive' and opts.seek_mode ~= 'proportional' then
    msg.error('The option "seek_mode" supports the values "adaptive" and "proportional"')
end

local unpack = table.unpack or unpack

local function clamp(value, min_value, max_value)
    return math.min(max_value, math.max(min_value, value))
end

local function send_hud(kind, a, b)
    local args = { 'script-message-to', 'dux_ui', 'hud', kind }
    if a ~= nil then args[#args + 1] = tostring(a) end
    if b ~= nil then args[#args + 1] = tostring(b) end
    mp.commandv(unpack(args))
end

local scale = 1
mp.observe_property('display-hidpi-scale', 'number', function(_, val)
    if val == nil then scale = 1
    else scale = val end
end)

-- ---------------------------------------------------------------------------
-- Dux brightness controller (mirrors PiliPlus CP201/CP235 behaviour)
-- ---------------------------------------------------------------------------

local DMS = '/usr/bin/dms'
local panel_name = opts.brightness_device:match('^backlight:(.+)$')

local function file_exists(path)
    local f = io.open(path, 'r')
    if f then f:close(); return true end
    return false
end

local brightness_available = panel_name ~= nil
    and file_exists(DMS)
    and file_exists('/sys/class/backlight/' .. panel_name .. '/actual_brightness')

local function run_dms(args)
    local res = utils.subprocess({
        args = args,
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    })
    if not res then return nil end
    if res.error_string and res.error_string ~= '' then return nil end
    if res.error and res.error ~= '' then return nil end
    return res
end

local function parse_brightness_get(out)
    if type(out) ~= 'string' then return nil end
    for line in out:gmatch('[^\r\n]+') do
        local dev, pct = line:match('^(.-):%s+(%d+)%%')
        if dev then
            local p = tonumber(pct)
            if p and p >= 0 and p <= 100 and dev == opts.brightness_device then
                return p
            end
        end
    end
    return nil
end

local function is_set_success(out, percent, device)
    if type(out) ~= 'string' then return false end
    local expected = string.format('Brightness set to %d%% on %s', percent, device)
    for line in out:gmatch('[^\r\n]+') do
        if line:match('^%s*(.-)%s*$') == expected then
            return true
        end
    end
    return false
end

local bright = {
    generation = 0,
    ended = true,
    aborted = false,
    status_gen = -1,
    device = nil,
    logical = nil,
    pending = 0,
    desired = nil,
    last_requested = nil,
    last_dispatch = nil,
    timer = nil,
}

local BRIGHT_THROTTLE = (tonumber(opts.brightness_throttle_ms) or 50) / 1000
local BRIGHT_MIN = tonumber(opts.brightness_min) or 5
local BRIGHT_MAX = tonumber(opts.brightness_max) or 100
local BRIGHT_RANGE = tonumber(opts.brightness_range) or 3

local function bright_cancel_timer()
    if bright.timer then
        bright.timer:kill()
        bright.timer = nil
    end
end

local function bright_pump()
    if bright.aborted then return end

    if bright.status_gen ~= bright.generation then
        bright.status_gen = bright.generation
        local res = run_dms({ DMS, 'brightness', 'get', opts.brightness_device })
        if not res or res.status ~= 0 then
            bright.aborted = true
            msg.warn('brightness: dms get failed')
            return
        end
        local pct = parse_brightness_get(res.stdout)
        if not pct then
            bright.aborted = true
            msg.warn('brightness: cannot parse dms get output')
            return
        end
        bright.device = opts.brightness_device
        bright.last_requested = pct
        local logical = pct + bright.pending
        bright.pending = 0
        bright.logical = math.max(BRIGHT_MIN, math.min(BRIGHT_MAX, logical))
        bright.desired = math.floor(bright.logical + 0.5)
    end

    local desired = bright.desired
    local device = bright.device
    if not desired or not device or desired == bright.last_requested then
        return
    end

    local now = mp.get_time()
    if not bright.ended and bright.last_dispatch
        and (now - bright.last_dispatch) < BRIGHT_THROTTLE then
        if not bright.timer then
            bright.timer = mp.add_timeout(BRIGHT_THROTTLE - (now - bright.last_dispatch), function()
                bright.timer = nil
                bright_pump()
            end)
        end
        return
    end

    bright_cancel_timer()
    bright.last_dispatch = now
    local target = desired
    bright.last_requested = target
    local res = run_dms({
        DMS, 'ipc', 'call', 'brightness', 'set', tostring(target), device,
    })
    if not res or res.status ~= 0 or not is_set_success(res.stdout, target, device) then
        bright.aborted = true
        bright.desired = nil
        msg.warn('brightness: dms set failed for ' .. tostring(target) .. '%')
        return
    end
end

local function bright_begin()
    bright_cancel_timer()
    bright.generation = bright.generation + 1
    bright.ended = false
    bright.aborted = false
    bright.device = nil
    bright.logical = nil
    bright.pending = 0
    bright.desired = nil
    bright.last_requested = nil
    bright.last_dispatch = nil
    bright_pump()
end

local function bright_end()
    if bright.ended then return end
    bright.ended = true
    bright_cancel_timer()
    bright_pump()
end

local function bright_drag(fraction_delta)
    if bright.ended or bright.aborted then return end
    if not fraction_delta or fraction_delta == 0 then return end
    if not bright.logical then
        bright.pending = bright.pending + fraction_delta * 100
        return
    end
    bright.logical = math.max(BRIGHT_MIN,
        math.min(BRIGHT_MAX, bright.logical + fraction_delta * 100))
    local target = math.floor(bright.logical + 0.5)
    if target ~= bright.desired then
        bright.desired = target
        bright_pump()
    end
end

-- ---------------------------------------------------------------------------
-- Gesture state
-- ---------------------------------------------------------------------------

local drag_total = 0
local ds_w, ds_h = nil, nil
local ds_time = nil
local ds_dur = nil
local ds_vol = nil
local ds_vol_max = nil
local ds_speed = nil
local drag_kind = nil
local seek_time = nil
local seek_preview_timer = nil
local fullscreen_preview = nil

local function do_seek(t, fast)
    if not t then return end
    mp.commandv('no-osd', 'seek', string.format('%.3f', t),
        fast and 'absolute+keyframes' or 'absolute+exact')
end

local function cancel_seek_preview()
    if seek_preview_timer then
        seek_preview_timer:kill()
        seek_preview_timer = nil
    end
end

-- During a drag, preview seeks are throttled to one every 50 ms (keyframe
-- seeks only); drag_end performs the final exact seek.
local function schedule_seek_preview()
    if seek_preview_timer then return end
    seek_preview_timer = mp.add_timeout(0.05, function()
        seek_preview_timer = nil
        if drag_kind == 'seek' and seek_time then
            do_seek(seek_time, true)
        end
    end)
end

-- Damped adaptive seek mapping (matches Video Touch Enhancer · Dux):
-- the full-screen span is decoupled from duration (~90 s by default), the
-- normalized distance is raised to gamma, and the span is clamped between a
-- floor/ceil fraction of the clip duration so short clips stay usable and
-- very long films can still cover a meaningful range.
local function resolve_seek_span(duration)
    local base = clamp(tonumber(opts.seek_full_span) or 90, 5, 600)
    local floor_frac = clamp(tonumber(opts.seek_span_floor_frac) or 0, 0, 0.2)
    local ceil_frac = clamp(tonumber(opts.seek_span_ceil_frac) or 0.5, 0.05, 1)
    local floor = math.min(duration, math.max(15, duration * floor_frac))
    local ceil = math.min(duration, math.max(floor, duration * ceil_frac))
    return clamp(base, floor, ceil)
end

local function seek_delta_from_drag(drag_dx, width, duration, position)
    if not duration or duration <= 0 or not width or width <= 0 then return 0 end
    local span = resolve_seek_span(duration)
    local gamma = clamp(tonumber(opts.seek_damping) or 1.5, 1, 3)
    local magnitude = (clamp(math.abs(drag_dx) / width, 0, 1) ^ gamma) * span
    local delta = drag_dx < 0 and -magnitude or magnitude
    local target = clamp(position + delta, 0, duration)
    return target - position
end

local function drag_playlist(dx)
    drag_total = drag_total + dx
    local threshold = 80 * scale
    if math.abs(drag_total) >= threshold then
        send_hud('item', drag_total > 0 and 'prev' or 'next')
    end
end

local function drag_playlist_end()
    local threshold = 80 * scale
    if math.abs(drag_total) < threshold then return end
    if drag_total > 0 then
        mp.commandv('playlist-prev')
    else
        mp.commandv('playlist-next')
    end
end

local function drag_seek(dx)
    if not ds_dur or ds_dur <= 0 then return end
    drag_total = drag_total + dx
    if opts.seek_mode == 'adaptive' then
        seek_time = ds_time + seek_delta_from_drag(drag_total, ds_w, ds_dur, ds_time)
    elseif opts.proportional_seek then
        seek_time = drag_total / ds_w * ds_dur * opts.seek_scale + ds_time
    else
        seek_time = drag_total * opts.seek_scale / scale + ds_time
    end
    if seek_time < 0 then seek_time = 0 end
    if seek_time > ds_dur then seek_time = ds_dur end

    schedule_seek_preview()
    send_hud('seek', seek_time, ds_dur)
end

local function drag_volume(dy)
    drag_total = drag_total + dy
    local vol = math.floor(-drag_total / ds_h * 100 + ds_vol + 0.5)
    local max_vol = ds_vol_max or 100
    if vol < 0 then vol = 0 end
    if vol > max_vol then vol = max_vol end
    mp.commandv('no-osd', 'set', 'volume', vol)
    send_hud('volume', vol)
end

local function drag_speed(dy)
    drag_total = drag_total + dy
    local speed = math.floor((-drag_total / ds_h * 3 + ds_speed) * 10 + 0.5) / 10
    if speed < 0.1 then speed = 0.1 end
    if speed > 5 then speed = 5 end
    mp.commandv('no-osd', 'set', 'speed', speed)
    send_hud('speed', speed)
end

local function drag_init(dx, dy)
    ds_w, ds_h = mp.get_osd_size()
    if not ds_w or ds_w <= 0 or not ds_h or ds_h <= 0 then return nil end
    local vertical = dx * dx < dy * dy
    local mouse = mp.get_property_native('mouse-pos')
    if not mouse then return nil end
    if vertical then
        if mouse.x < ds_w / 3 then
            if brightness_available then
                bright_begin()
                return 'brightness'
            end
            ds_speed = mp.get_property_number('speed') or 1
            return 'speed'
        elseif mouse.x > ds_w * 2 / 3 then
            ds_vol = mp.get_property_number('volume') or 100
            ds_vol_max = mp.get_property_number('volume-max') or 130
            return 'volume'
        else
            return 'fullscreen'
        end
    else
        if opts.horizontal_drag == 'playlist' then
            return 'playlist'
        elseif opts.horizontal_drag == 'seek' then
            ds_time = mp.get_property_number('playback-time') or 0
            ds_dur = mp.get_property_number('duration') or 0
            if ds_dur <= 0 then return nil end
            return 'seek'
        end
    end
    return nil
end

local function drag(dx, dy)
    dx, dy = tonumber(dx) or 0, tonumber(dy) or 0
    if not drag_kind then drag_kind = drag_init(dx, dy) end
    if drag_kind == 'volume' then
        drag_volume(dy)
    elseif drag_kind == 'speed' then
        drag_speed(dy)
    elseif drag_kind == 'brightness' then
        bright_drag(-dy / ((ds_h or 600) * BRIGHT_RANGE))
    elseif drag_kind == 'playlist' then
        drag_playlist(dx)
    elseif drag_kind == 'seek' then
        drag_seek(dx)
    elseif drag_kind == 'fullscreen' then
        drag_total = drag_total + dy
        local threshold = (tonumber(opts.fullscreen_drag_distance) or 60) * scale
        local target = nil
        if drag_total >= threshold then
            target = true
        elseif drag_total <= -threshold then
            target = false
        end
        local was = mp.get_property_native('fullscreen') and true or false
        if target ~= nil and target ~= was then
            if fullscreen_preview ~= target then
                fullscreen_preview = target
                send_hud('fullscreen_preview', target and '1' or '0')
            end
        elseif fullscreen_preview ~= nil then
            fullscreen_preview = nil
            mp.commandv('script-message-to', 'dux_ui', 'hud_clear')
        end
    end
end

local function drag_start()
    if not bright.ended then bright_end() end
    drag_total = 0
    drag_kind = nil
    seek_time = nil
    fullscreen_preview = nil
    cancel_seek_preview()
end

local function drag_end()
    if drag_kind == 'brightness' then
        bright_end()
    elseif drag_kind == 'playlist' then
        drag_playlist_end()
    elseif drag_kind == 'seek' then
        cancel_seek_preview()
        if seek_time then do_seek(seek_time, false) end
    elseif drag_kind == 'fullscreen' then
        local threshold = (tonumber(opts.fullscreen_drag_distance) or 60) * scale
        local target = nil
        if drag_total >= threshold then
            target = true
        elseif drag_total <= -threshold then
            target = false
        end
        local was = mp.get_property_native('fullscreen') and true or false
        fullscreen_preview = nil
        if target ~= nil and target ~= was then
            mp.set_property_bool('fullscreen', target)
            send_hud('fullscreen', target and '1' or '0')
        else
            mp.commandv('script-message-to', 'dux_ui', 'hud_clear')
        end
    end
    drag_total = 0
    ds_vol = nil
    ds_vol_max = nil
    ds_speed = nil
    ds_time = nil
    ds_dur = nil
    seek_time = nil
    drag_kind = nil
end

mp.register_script_message('drag', drag)
mp.register_script_message('drag_start', drag_start)
mp.register_script_message('drag_end', drag_end)
