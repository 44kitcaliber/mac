-- Optional compositor visual overrides for the Mac Look.
-- Loaded after Lerp's base Hyprland configuration so swapping Looks
-- (e.g. mac <-> windows <-> native) updates window chrome cleanly.
if hl and hl.config then
    hl.config({
        decoration = {
            rounding = 12,
        },
    })
end
