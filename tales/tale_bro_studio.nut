// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_random_perk@dev mod_bro_studio@dev stdlib@dev mod_reforged

local setting = @(id) ::BroStudio.Mod.ModSettings.getSetting(id);

test("Bro Studio counts veterans from level 15 too", function (t) {
    local ids = ["perksVeteran" "attrsVeteran"];
    t.eq(ids.map(@(id) setting(id).getValue()), [15 15]);
    // Set before the mod, comes from a save or from the settings file
    foreach (id in ids) setting(id).set(11, false, false);
    t.eq(ids.map(@(id) setting(id).getValue()), [15 15]);

    local bro = ::Tales.hire("farmhand_background"), got = [];
    bro.getSkills().removeByID("perk.student");
    bro.m.Level = 10;
    for (local level = 11; level <= 19; level++) {
        local points = bro.m.PerkPoints;
        bro.m.XP = ::Const.LevelXP[level - 1];
        bro.updateLevel();
        got.push(bro.m.PerkPoints - points);
    }
    // Reforged gives one each 4 veteran levels
    t.eq(got, [1 1 1 1 1 0 0 0 1]);
});
