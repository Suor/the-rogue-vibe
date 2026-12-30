// Other mods' settings as they go best with Vibe, what the player has saved comes over these
local hasStudio = ::Hooks.hasMod("mod_bro_studio");
local function setDefault(_mod, _id, _value) {
    local setting = _mod.ModSettings.getSetting(_id);
    setting.setBaseValue(_value);
    setting.set(_value, false, false);
}

if (hasStudio) {
    setDefault(::BroStudio.Mod, "traitsNum", 1);
    // Vanilla's permanent injuries mostly make a bro useless
    if (::Hooks.hasMod("mod_perma_hackflow")) setDefault(::BroStudio.Mod, "permChance", 5);
    setDefault(::BroStudio.Mod, "talentsMax", 4);
    setDefault(::BroStudio.Mod, "talentsChance", 60);
}

// More talents go with auto-battle. The player's own numbers stay
::Vibe.setTalents <- function () {
    if (!hasStudio) return;
    local settings = ["talentsMax" "talentsChance"]
        .map(@(id) ::BroStudio.Mod.ModSettings.getSetting(id));
    local usual = [3 50], more = [4 60];
    local to = Modes.AutoBattle ? more : usual, from = Modes.AutoBattle ? usual : more;
    local isDefault = settings[0].getValue() == from[0] && settings[1].getValue() == from[1];
    foreach (i, setting in settings) {
        setting.setBaseValue(to[i]);
        if (isDefault) setting.set(to[i], false, false);
    }
}

if (::Hooks.hasMod("mod_elite_few")) {
    setDefault(::EliteFew.Mod, "multiplier", 4);
    setDefault(::EliteFew.Mod, "eventMultiplier", 10);
}
