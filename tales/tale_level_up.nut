// mode: campaign seed=bbtest-battle
// matrix: reforged, hardened
// mods: mod_vibe@dev mod_random_perk@dev stdlib@dev
//       reforged: mod_reforged
//       hardened: mod_hardened

// A hired one with no traits or injuries of his own
local hire = function (_background) {
    local bro = ::Tales.hire(_background + "_background");
    foreach (s in bro.getSkills().query(::Const.SkillType.Trait
            | ::Const.SkillType.PermanentInjury))
        if (!s.isType(::Const.SkillType.Background)) bro.getSkills().remove(s.get());
    return bro;
}
local choicesOf = @(_bro) ::UIDataHelper.convertEntityToUIData(_bro, null).vibe.Choices;

test("traits and backgrounds change how many cards there are, 1 to 4", function (t) {
    local got = [];
    foreach (scripts in [
        [], ["traits/bright_trait"], ["traits/dumb_trait"], ["traits/determined_trait"],
        ["injury_permanent/brain_damage_injury"], ["perks/perk_student"],
        ["traits/cocky_trait"], ["traits/old_trait"],
        ["traits/dumb_trait" "injury_permanent/brain_damage_injury"],
        ["traits/dumb_trait" "injury_permanent/brain_damage_injury" "traits/determined_trait"],
        ["traits/bright_trait" "perks/perk_student"]
    ]) {
        local bro = hire("farmhand");
        foreach (script in scripts) bro.getSkills().add(::new("scripts/skills/" + script));
        got.push(choicesOf(bro));
    }
    t.eq(got, [3 4 2 2 2 4 2 2 1 1 4]);
});

test("wild backgrounds take one card away, learned ones add one", function (t) {
    local got = [];
    foreach (name in ["barbarian" "wildman" "slave_barbarian" "slave"
                      "historian" "historian_southern" "apprentice"])
        got.push(choicesOf(hire(name)));
    t.eq(got, [2 2 2 3 4 4 4]);
});

foreach (pair in [["traits/mad_trait", [2 3 4]], ["traits/irrational_trait", [2 3 4]],
                  ["injury_permanent/traumatized_injury", [2 3]]]) {
local script = pair[0], expected = pair[1];
test(script + " changes the number of cards at random each level", function (t) {
    local bro = hire("farmhand"), counts = {};
    bro.getSkills().add(::new("scripts/skills/" + script));
    for (local i = 0; i < 40; i++) {
        bro.m.LevelUpsSpent = i;
        local count = choicesOf(bro);
        t.eq(choicesOf(bro), count, "the same until spent");
        counts[count] <- true;
    }
    local seen = [];
    foreach (count, _ in counts) seen.push(count);
    seen.sort();
    t.eq(seen, expected);
});
}

test("battles and events give twice the experience", function (t) {
    // Hardened has raised it itself
    local mult = 2 * (::Hooks.hasMod("mod_hardened") ? 1.0 : 0.85);
    local bro = hire("farmhand");
    bro.m.XP = 0;
    bro.addXP(1000, false);
    local unscaled = bro.m.XP;
    bro.m.XP = 0;
    bro.addXP(1000);
    t.eq([unscaled, bro.m.XP], [2000, ::Math.floor(1000 * mult
        * ::Const.Difficulty.XPMult[::World.Assets.getDifficulty()] * ::World.Assets.m.XPMult)]);
});

test("events, contracts and the potion tell the experience really given", function (t) {
    local tag = @(_n) "[color=#135213]" + _n + "[/color]";
    foreach (script in ["events/event" "contracts/contract"]) {
        local obj = ::new("scripts/" + script);
        obj.m.ActiveScreen = {List = [
            {id = 1, icon = "", text = "Hans gains " + tag("+200") + " Experience"}
            {id = 2, icon = "", text = "You gain " + tag(250) + " Crowns and " + tag(100)
                + " Experience"}
            {id = 3, icon = "", text = "You gain " + tag(250) + " Crowns"}
            {id = 4, icon = "", text = "Ганс: " + tag("+50") + " к опыту"}
        ]};
        foreach (_ in [1 2])
            t.eq(obj.getUIList()[0].items.map(@(i) i.text), [
                "Hans gains " + tag("+400") + " Experience"
                "You gain " + tag(250) + " Crowns and " + tag(200) + " Experience"
                "You gain " + tag(250) + " Crowns"
                "Ганс: " + tag("+100") + " к опыту"
            ], script);
    }
    local bro = hire("farmhand"), potion = ::new("scripts/items/misc/anatomist/"
        + "grand_diviner_potion_item");
    local told = potion.getTooltip().filter(@(_, l) "text" in l && l.text.find("levels") != null);
    t.eq(told.map(@(l) l.text), ["Immediately gain 13 levels worth of XP"]);
    bro.m.Level = 1;
    bro.m.XP = 0;
    potion.onUse(bro);
    t.eq(bro.getLevel(), 14);
});

test("a brother of level 15 is paid as one of 11 was", function (t) {
    local bro = hire("farmhand"), back = bro.getBackground();
    // Enough to see the difference in whole crowns
    back.m.DailyCost *= 100;
    local wage = ::Math.round(back.m.DailyCost * back.m.DailyCostMult)
        * bro.getCurrentProperties().DailyWageMult * ::World.Assets.m.DailyWageMult;
    local got = [], veteran = ::Hooks.hasMod("mod_hardened") ? 1.015 : 1.03;
    foreach (level in [1 8 15 17]) {
        bro.m.Level = level;
        bro.getSkills().update();
        got.push(bro.getDailyCost());
    }
    // Half of the way, the end of it, 2 veteran levels more
    t.eq(got, [1.0 ::Math.pow(1.1, 5) ::Math.pow(1.1, 10) ::Math.pow(1.1, 10) * veteran * veteran]
        .map(@(m) ::Math.max(0, wage * m)));
});

test("enemies see a company of level 15 as one of 11", function (t) {
    local party = ::World.State.getPlayer(), roster = ::World.getPlayerRoster().getAll();
    local empty = 10.0 * ::Math.max(0, ::World.Assets.getBrothersScaleMin() - roster.len());
    local got = [];
    foreach (level in [1 8 15 17]) {
        foreach (bro in roster) bro.m.Level = level;
        party.updateStrength();
        got.push(::Math.round((party.getStrength() - empty) / roster.len()));
    }
    // Hardened has its own formula, not growing with veteran levels
    t.eq(got, ::Hooks.hasMod("mod_hardened") ? [10 30 86 86] : [10 20 30 34]);
    t.eq([roster[0].m.Level, ::Const.XP.MaxLevelWithPerkpoints], [17 15]);
});

test("perk points and rolls come until level 15", function (t) {
    local bro = hire("farmhand");
    bro.m.Level = 1;
    bro.m.LevelUps = 0;
    bro.setPerkPoints(0);
    bro.m.Attributes = [];
    bro.fillAttributeLevelUpValues(::Const.XP.MaxLevelWithPerkpoints - 1);
    ::Reforged.expandLevelXP(16);
    bro.m.XP = ::Const.LevelXP[15];
    bro.updateLevel();
    t.eq([bro.getLevel(), bro.getPerkPoints(), bro.m.LevelUps, bro.m.Attributes[0].len()],
        [16, 14, 15, 14]);
});

test("brothers saved before the mod get the rolls they lack", function (t) {
    // Level, level ups not spent, rolls they had
    local cases = [[1 0 10], [5 2 8], [11 0 0], [13 1 1], [17 0 0]];
    foreach (i, c in cases) {
        local bro = hire("farmhand");
        bro.setName("Old " + i);
        bro.m.Level = c[0];
        bro.m.LevelUps = c[1];
        bro.m.Attributes = [];
        bro.fillAttributeLevelUpValues(c[2]);
        if (i == 0) t.state.rolls <- clone bro.m.Attributes[4];
    }
    t.save("old");
    yield t.load("old");
    local got = array(cases.len());
    foreach (bro in t.roster()) {
        local name = bro.getNameOnly();
        if (name.find("Old ") == 0) got[name.slice(4).tointeger()] = bro.m.Attributes[0].len();
        if (name == "Old 0") t.eq(bro.m.Attributes[4].slice(0, 10), t.state.rolls, "the same");
    }
    t.eq(got, [14 12 4 3 0]);
});
