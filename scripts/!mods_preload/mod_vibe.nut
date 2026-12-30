local def = ::Vibe <- {
    ID = "mod_vibe"
    Name = "The Rogue Vibe"
    Version = "0.1.0"
}
local mod = def.mh <- ::Hooks.register(def.ID, def.Version, def.Name);
mod.require("stdlib >= 2.7", "mod_reforged >= 0.9.0", "mod_random_perk >= 0.6.0");
// It undoes Reforged's shields too, Shield Expert would halve the damage twice
mod.conflictWith("mod_fix_reforged");

mod.queue("<mod_reforged", function () {
    ::include("vibe/vanilla");
});
mod.queue(">mod_reforged", ">mod_rosetta", function () {
    ::include("vibe/rosetta_ru");
    ::include("vibe/reach");
    ::include("vibe/shields");
    ::include("vibe/gladiators");
    ::include("vibe/survival");
    ::Hooks.registerLateJS("ui/mods/vibe/reach.js");
    ::Hooks.registerLateJS("ui/mods/vibe/character_screen.js");
    ::Hooks.registerCSS("ui/mods/vibe/character_screen.css");
});
// Hardened's limit in battle is at least the current formation, 4 more on top of it would pile up
mod.queue(">mod_reforged", "<mod_hardened", function () {
    ::include("vibe/roster");
});
// Hardened sets the weights of contracts and the price of a throwing spear, ours go on top
mod.queue(">mod_reforged", ">mod_hardened", function () {
    def.msu <- ::MSU.Class.Mod(def.ID, def.Version, def.Name);
    ::include("vibe/variety");
    ::include("vibe/marksmen");
});
mod.queue(">mod_random_perk", ">mod_hardened", ">mod_rosetta", function () {
    ::include("vibe/level_up");
    ::Hooks.registerLateJS("ui/mods/vibe/level_up.js");
    ::Hooks.registerCSS("ui/mods/vibe/level_up.css");
});
mod.queue(">mod_random_perk", ">mod_rosetta", function () {
    def.msu.Keybinds.addJSKeybind("level_up", "u", "Level up",
        "On the character screen, offers cards to choose a level up from.");
    // MSU gives a setting its saved value here, a locked one won't take it
    mod.hook("scripts/root_state", function (q) {
        q.onInit = @(__original) function () {
            __original();
            // Rosetta doesn't know a description with a lock reason added
            local _ = "Rosetta" in getroottable() ? ::Rosetta._ : @(s) s;
            local choices = ::RandomPerk.Mod.ModSettings.getSetting("choices");
            choices.setDescription(_(choices.Description));
            choices.lock(_("The Rogue Vibe sets it by a brother's traits"));
        }
    });
}, ::Hooks.QueueBucket.Late);
mod.queue(">mod_reforged", ">backgroundBonuses", ">mod_rosetta", function () {
    ::include("vibe/lucky");
    ::Hooks.registerLateJS("ui/mods/vibe/loot_panel.js");
    ::Hooks.registerCSS("ui/mods/vibe/loot_panel.css");
}, ::Hooks.QueueBucket.Late);
mod.queue(">mod_reforged", function () {
    ::Vibe.hideReachPerks();
}, ::Hooks.QueueBucket.AfterHooks);
mod.queue(">mod_reforged", function () {
    ::include("vibe/perk_texts");
    ::Vibe.describeSurvival();
}, ::Hooks.QueueBucket.FirstWorldInit);
