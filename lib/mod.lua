local Hid = require 'core/hid'

local function hid_merger_init()
    local merge_patterns = {
        {
            pattern = "Kensington SlimBlade Pro",
            name = "slimblade trackball",
            mouse_only = true
        },
        {
            pattern = "Endgame",
            name = "endgame trackball",
            mouse_only = true
        }
    }

    local secondary_id_to_primary_id = {}
    local name_to_primary_id = {}

    local orig_add = _norns.hid.add
    _norns.hid.add = function(id, name, types, codes, dev, guid)
        local matched
        for _,v in ipairs(merge_patterns) do
            if name:match(v.pattern) then
                matched = v
                name = v.name
                if name_to_primary_id[name] then
                    secondary_id_to_primary_id[id] = name_to_primary_id[name]
                    return
                else
                    name_to_primary_id[name] = id
                    break
                end
            end
        end

        orig_add(id, name, types, codes, dev, guid)

        if matched and matched.mouse_only then
            local d = Hid.devices[id]
            if d then
                d.is_ascii_keyboard = false
                d.is_gamepad = false
            end
        end
    end

    local orig_remove = _norns.hid.remove
    _norns.hid.remove = function(id)
        if secondary_id_to_primary_id[id] then secondary_id_to_primary_id[id] = nil; return end

        for secondary_id, primary_id in pairs(secondary_id_to_primary_id) do
            if primary_id == id then secondary_id_to_primary_id[secondary_id] = nil end
        end

        for k, v in pairs(name_to_primary_id) do
            if v == id then name_to_primary_id[k] = nil end
        end
        orig_remove(id)
    end

    local orig_event = _norns.hid.event
    _norns.hid.event = function(id, type, code, value)
        orig_event(secondary_id_to_primary_id[id] or id, type, code, value)
    end
end

hid_merger_init()
