// What the player chooses as a campaign starts, kept in its save
local mod = ::Vibe.mh;

::Vibe.Modes <- {AutoBattle = true, RogueLevelUp = true};

local function lockSettings() {
    local choices = ::RandomPerk.Mod.ModSettings.getSetting("choices");
    choices.unlock();
    if (::Vibe.Modes.RogueLevelUp) choices.lock("The Rogue Vibe sets it by a brother's traits");

    // TODO: a better way, the player can't move these now
    if (::Hooks.hasMod("mod_bro_studio")) foreach (id in ["perksVeteran" "attrsVeteran"]) {
        local setting = ::BroStudio.Mod.ModSettings.getSetting(id);
        setting.unlock();
        setting.set(::Const.XP.MaxLevelWithPerkpoints, false, false);
        setting.lock("The Rogue Vibe sets it by how the campaign is played");
    }
}

::Vibe.setModes <- function (_autoBattle, _rogueLevelUp) {
    Modes.AutoBattle = _autoBattle;
    Modes.RogueLevelUp = _rogueLevelUp;
    ::Const.XP.MaxLevelWithPerkpoints = 11 + (_autoBattle ? 3 : 0) + (_rogueLevelUp ? 1 : 0);
    setTalents();
    lockSettings();
}

mod.hook("scripts/ui/screens/menu/modules/new_campaign_menu_module", function (q) {
    q.onStartButtonPressed = @(__original) function (_settings) {
        local modes = "vibe" in _settings ? _settings.vibe
            : {AutoBattle = true, RogueLevelUp = true};
        ::Vibe.setModes(modes.AutoBattle, modes.RogueLevelUp);
        __original(_settings);
    }
});
mod.hook("scripts/states/world_state", function (q) {
    q.onBeforeSerialize = @(__original) function (_out) {
        __original(_out);
        local meta = _out.getMetaData();
        foreach (name, isOn in ::Vibe.Modes) meta.setString("Vibe." + name, isOn ? "on" : "off");
    }
    // Brothers are read by the last level with a perk, so before them.
    // A campaign from before the choice has both
    q.onBeforeDeserialize = @(__original) function (_in) {
        __original(_in);
        local meta = _in.getMetaData();
        ::Vibe.setModes(meta.getString("Vibe.AutoBattle") != "off",
                        meta.getString("Vibe.RogueLevelUp") != "off");
    }
    // MSU has brought back the values and locks from the save
    q.onDeserialize = @(__original) function (_in) {
        __original(_in);
        lockSettings();
    }
});
