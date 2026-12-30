// mode: campaign seed=bbtest-battle
// mods: mod_vibe_vanilla tnf_originals stdlib@dev mod_modern_hooks

test("with the original mods installed ours leave it to them", function (t) {
    local lines = @(_name) ::new("scripts/skills/traits/" + _name + "_trait").getTooltip().len();
    local event = ::World.Events.getEvent("event.bowyer_crafts_masterwork");
    t.eq([lines("eagle_eyes"), lines("night_owl"),
          ::new("scripts/items/weapons/throwing_spear").getAmmoMax(),
          event.m.Cooldown > 100.0 * ::World.getTime().SecondsPerDay], [3, 3, 0, true]);
});
