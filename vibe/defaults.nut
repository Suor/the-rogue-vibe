// Other mods' settings as they go best with Vibe, what the player has saved comes over these
local function setDefault(_mod, _id, _value) {
    local setting = _mod.ModSettings.getSetting(_id);
    setting.setBaseValue(_value);
    setting.set(_value, false, false);
}

if (::Hooks.hasMod("mod_bro_studio")) {
    setDefault(::BroStudio.Mod, "traitsNum", 1);
    // Vanilla's permanent injuries mostly make a bro useless
    if (::Hooks.hasMod("mod_perma_hackflow")) setDefault(::BroStudio.Mod, "permChance", 5);
}
if (::Hooks.hasMod("mod_elite_few")) {
    setDefault(::EliteFew.Mod, "multiplier", 4);
    setDefault(::EliteFew.Mod, "eventMultiplier", 10);
}
