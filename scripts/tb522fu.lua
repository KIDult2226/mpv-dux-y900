-- Apply a single panel transform, never two overlapping auto-profiles.
-- On the internal display, let niri switch the connector for fullscreen PQ.
-- Never apply the SDR panel LUT on top of the hardware HDR calibration.
local mp = require 'mp'
local opts = { output = 'DSI-1' }
require('mp.options').read_options(opts, 'tb522fu')
local active, bypass = nil, false
local function update()
    local video = mp.get_property_native('video-params')
    local screens = mp.get_property_native('display-names')
    local wanted
    if video then
        local hdr = video.gamma == 'pq' or video.gamma == 'hlg'
        local panel = screens and #screens == 1 and screens[1] == opts.output
        if panel and not bypass then
            if video.gamma == 'pq' then
                wanted = 'tb522fu-pq'
            else
                local wide = hdr or video.primaries == 'bt.2020' or video.primaries == 'display-p3'
                wanted = wide and 'tb522fu-p3' or 'tb522fu-srgb'
            end
        elseif hdr then
            wanted = 'tb522fu-hdr-to-sdr'
        end
    end
    if wanted == active then return end
    if active then mp.commandv('apply-profile', active, 'restore') end
    active = wanted
    if wanted then mp.commandv('apply-profile', wanted) end
end
mp.observe_property('video-params', 'native', update)
mp.observe_property('display-names', 'native', update)
mp.add_key_binding('Ctrl+Alt+c', 'toggle-panel-calibration', function()
    bypass = not bypass
    update()
    mp.osd_message('Y900: ' .. (active or 'SDR'))
end)
