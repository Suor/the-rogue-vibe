// mode: menu
// stages: fresh -> saved -> no_perma
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
//       mod_bro_studio@dev mod_elite_few@dev
//       fresh: mod_perma_hackflow@dev
//       saved: mod_perma_hackflow@dev

// Vibe's defaults of other mods' settings

local values = function () {
    local bs = ::BroStudio.Mod.ModSettings, ef = ::EliteFew.Mod.ModSettings;
    return [bs.getSetting("traitsNum"), bs.getSetting("permChance"),
            bs.getSetting("talentsMax"), bs.getSetting("talentsChance"),
            bs.getSetting("talentsRandomStart"),
            ef.getSetting("multiplier"), ef.getSetting("eventMultiplier"),
            ef.getSetting("allowSlaves")].map(@(s) s.getValue());
}

stage("fresh", function () {
    test("a trait more, 5% injured, 3-4 talents, 4% masters, 10% in events", function (t) {
        t.eq(values(), [1, 5, 4, 60, "fit", 4, 10, false]);
        // The player's own, for the next launch
        ::BroStudio.Mod.ModSettings.getSetting("traitsNum").set(0);
        ::EliteFew.Mod.ModSettings.getSetting("multiplier").set(2);
    });
});

stage("saved", function () {
    test("what the player has set stays, a reset takes Vibe's", function (t) {
        t.eq(values(), [0, 5, 4, 60, "fit", 2, 10, false]);
        local setting = ::EliteFew.Mod.ModSettings.getSetting("multiplier");
        setting.reset();
        t.eq(setting.getValue(), 4);
    });
});

test("no permanent injuries without Hackflow's ones", function (t) {
    t.eq(values(), [0, 0, 4, 60, "fit", 4, 10, false]);
});
