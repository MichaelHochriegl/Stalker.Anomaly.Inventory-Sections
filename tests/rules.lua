-- Save and category rules need only the layout module, even on a CI runner.
local function addon(name, dependencies)
    local env = setmetatable(dependencies or {}, {__index = _G})
    env._G = env
    setfenv(assert(loadfile("gamedata/scripts/inventory_sections_" .. name .. ".script")), env)()
    return env
end

local layout = addon("layout")
local rules = addon("rules", {inventory_sections_layout = layout})
local save = {foreign = 42}
rules.save(save)
assert(save.foreign == 42 and not save.inventory_sections)

-- Existing version 1 saves can lack pairs. Keep independent fold states.
rules.load({inventory_sections = {
    version = 1, pinned = {"bandage"}, folded = {actor_bag = {medical = true}}
}})
assert(not next(rules.partners()) and rules.pin("bandage") == 1)
assert(rules.folds("actor_bag").medical and not rules.folds("npc_bag"))
rules.pair("medical", "food")
rules.pair("medical", "ammo")
rules.move("food", "first")
assert(rules.order()[1] == "medical" and rules.order()[2] == "food")
rules.swap("medical")
assert(rules.order()[1] == "food" and rules.order()[2] == "medical")
assert(#rules.order() == #layout.sequence())
rules.toggle_pin("medkit")
rules.assign("bandage", "tools")
assert(rules.resolve("bandage", layout.lookup("medical")).key == "tools")
for _, key in ipairs({"favorites", "junk", "loadout"}) do
    assert(rules.resolve("bandage", layout.lookup(key)).key == key)
end

-- Neither saving nor loading should share mutable tables with the engine.
rules.save(save)
rules.unpair("food")
rules.expand_all("actor_bag")
rules.toggle_pin("medkit")
rules.load(save)
save.inventory_sections.pairs[1][1] = "ammo"
save.inventory_sections.folded.actor_bag.medical = false
assert(rules.folds("actor_bag").medical and rules.pin("medkit") == 1)
assert(rules.pin("bandage") == 2 and rules.assignment("bandage") == "tools")
rules.automatic()
rules.save(save)
assert(#save.inventory_sections.order == 0 and save.inventory_sections.pairs[1][1] == "medical")
assert(rules.partners().medical == "food" and rules.partners().food == "medical")
rules.load(nil)
rules.save(save)
assert(save.foreign == 42 and not save.inventory_sections)
print("PASS  old saves, pair movement, pin and assignment priority, save isolation and reset")

local settings = {["inventory_sections/height"] = 100, ["inventory_sections/opacity"] = -1,
                  ["inventory_sections/counts"] = false}
local mcm = addon("mcm")
local defaults = mcm.settings()
assert(defaults.enabled and defaults.counts and defaults.height == 22 and defaults.opacity == 155)
mcm.ui_mcm = {get = function(key) return settings[key] end}
local actual = mcm.settings()
assert(actual.height == 30 and actual.opacity == 40 and actual.counts == false and actual.weights)
print("PASS  MCM defaults, bounds and independent switches")
