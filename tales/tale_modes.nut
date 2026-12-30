// mode: campaign seed=bbtest-battle
// matrix: reforged, hardened
// mods: mod_vibe@dev mod_random_perk@dev stdlib@dev
//       reforged: mod_reforged
//       hardened: mod_hardened

// Auto-battle and rogue level ups, chosen as a campaign starts

local hardened = ::Hooks.hasMod("mod_hardened");
local choices = @() ::RandomPerk.Mod.ModSettings.getSetting("choices");
local last = @() ::Const.XP.MaxLevelWithPerkpoints;
// Auto-battle, rogue level ups, the last level with a perk, experience for 100
local MODES = [[true, true, 15, 200], [true, false, 14, 175], [false, true, 12, 125],
               [false, false, 11, 100]];

test("a campaign started with no choice made has both", function (t) {
    t.eq(::Vibe.Modes, {AutoBattle = true, RogueLevelUp = true});
    t.eq([last(), choices().isLocked()], [15, true]);
});

foreach (row in MODES) {
local mode = row, name = "auto-battle " + row[0] + ", rogue level ups " + row[1];
test(name + ": levels, experience, places", function (t) {
    ::Vibe.setModes(mode[0], mode[1]);
    t.eq([last(), choices().isLocked()], [mode[2], mode[1]]);

    local bro = ::Tales.hire("farmhand_background");
    foreach (s in bro.getSkills().query(::Const.SkillType.Trait))
        if (!s.isType(::Const.SkillType.Background)) bro.getSkills().remove(s.get());
    t.eq(bro.m.Attributes[0].len(), mode[2] - 1, "rolls");
    bro.m.XP = 0;
    bro.addXP(100, false);
    t.eq(bro.m.XP, mode[3], "experience");

    local a = ::World.Assets;
    a.m.BrothersMax = 20;
    a.m.BrothersMaxInCombat = 12;
    if (!hardened) t.eq([a.getBrothersMax(), a.getBrothersMaxInCombat()],
        mode[0] ? [24, 16] : [20, 12]);
});

test(name + ": the last level with a perk costs and scares as 11 did", function (t) {
    ::Vibe.setModes(false, false);
    local bro = ::Tales.hire("farmhand_background");
    bro.getBackground().m.DailyCost *= 100;
    local measure = function (_level) {
        bro.m.Level = _level;
        bro.getSkills().update();
        return [bro.getDailyCost(), ::Math.round(bro.MV_getStrengthRaw())];
    }
    // Hardened's strength goes on by its own veteran levels
    local usual = [1 11 13].map(measure);
    ::Vibe.setModes(mode[0], mode[1]);
    local got = [1 last() last() + 2].map(measure);
    // A crown lost to rounding is fine
    foreach (i, pair in got) {
        t.eq(pair[1], usual[i][1], "strength");
        t.eq(::Math.abs(pair[0] - usual[i][0]) <= 1, true, pair[0] + " for " + usual[i][0]);
    }
});

test(name + ": kept in a save", function (t) {
    ::Vibe.setModes(mode[0], mode[1]);
    t.save("modes");
    ::Vibe.setModes(!mode[0], !mode[1]);
    yield t.load("modes");
    t.eq(::Vibe.Modes, {AutoBattle = mode[0], RogueLevelUp = mode[1]});
    t.eq([last(), choices().isLocked()], [mode[2], mode[1]]);
});
}

test("a new campaign takes what is chosen, not what the last one had", function (t) {
    ::Tales.Campaign.vibe <- {AutoBattle = false, RogueLevelUp = true};
    yield t.newCampaign();
    t.eq(::Vibe.Modes, {AutoBattle = false, RogueLevelUp = true});
    t.eq(t.roster()[0].m.Attributes[0].len(), 12 - t.roster()[0].getLevel()
        + t.roster()[0].m.LevelUps, "rolls of the first brother");
    delete ::Tales.Campaign.vibe;
});
