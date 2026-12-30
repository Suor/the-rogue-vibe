// mode: campaign seed=bbtest-battle
// stages: before -> with
// mods: mod_reforged stdlib@dev mod_random_perk@dev
//       with: mod_vibe@dev

stage("before", function () {
    test("a campaign without Vibe", function (t) {
        t.eq(::Const.XP.MaxLevelWithPerkpoints, 11);
    });
});

test("a campaign from before Vibe gets both auto-battle and rogue level ups", function (t) {
    t.eq(::Vibe.Modes, {AutoBattle = true, RogueLevelUp = true});
    t.eq([::Const.XP.MaxLevelWithPerkpoints, t.roster()[0].m.Attributes[0].len()], [15, 14]);
});
