// mode: campaign seed=bbtest-battle
// mods: mod_reforged mod_vibe@dev stdlib@dev

local HIDDEN = ["perk.rf_formidable_approach", "perk.rf_sweeping_strikes",
                "perk.rf_whirling_death", "perk.rf_rattle"];

test("reach perks are in no perk group", function (t) {
    local found = [];
    foreach (id, group in ::DynamicPerks.PerkGroups.LookupMap)
        foreach (perk in HIDDEN) if (group.hasPerk(perk)) found.push(id + " " + perk);
    t.eq(found, []);
});

test("perk texts don't mention reach or Hook Shield", function (t) {
    // The links as they are in parsed texts
    local parse = @(_link) ::Reforged.Mod.Tooltips.parseString("[x|" + _link + "]");
    local tokens = [];
    foreach (link in ["Concept.Reach", "Skill+rf_hook_shield_skill"]) {
        local text = parse(link);
        tokens.push(text.slice(text.find("=") + 1, text.find("]")));
    }
    local found = [];
    foreach (id, perk in ::Const.Perks.LookupMap) {
        if (HIDDEN.find(id) != null) continue;
        foreach (token in tokens) if (perk.Tooltip.find(token) != null) found.push(id);
    }
    foreach (key, text in ::Const.Strings.PerkDescription) {
        if (["RF_FormidableApproach", "RF_SweepingStrikes", "RF_WhirlingDeath", "RF_Rattle"]
            .find(key) != null) continue;
        foreach (token in tokens) if (text.find(token) != null) found.push(key);
    }
    t.eq(found, []);

    local count = @(_id, _what) split(::Const.Perks.findById(_id).Tooltip, "\n")
        .filter(@(_, line) line.find(_what) == 0).len();
    t.eq([count("perk.mastery.axe", "•"), count("perk.mastery.axe", "[color=#000ec1]")],
        [5, 1], "axe mastery: effects, active headers");
    t.eq(count("perk.mastery.dagger", "•"), 2, "dagger mastery effects");
});

test("weapon length doesn't change hit chance", function (t) {
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local bro = t.roster()[0], enemy = ::Tales.hostiles()[0];
        ::Tales.equip(bro, "scripts/items/weapons/greatsword");
        ::Tactical.getNavigator().teleport(enemy, ::Tales.freeNear(bro), null, null, false);
    }, function (t) {
        // Killing an enemy still on its way crashes the original game
        return !::Tactical.getNavigator().isTravelling(::Tales.hostiles()[0]);
    }, function (t) {
        local bro = t.roster()[0], enemy = ::Tales.hostiles()[0];
        t.state.distance <- bro.getTile().getDistanceTo(enemy.getTile());
        local reach = bro.getSkills().getSkillByID("special.rf_reach");
        bro.getSkills().buildPropertiesForUse(::Tales.attack(bro), enemy);
        t.state.reach <- [bro.getCurrentProperties().getReach()
            > enemy.getCurrentProperties().getReach(), reach.m.CurrBonus];
    }], @(t) t.roster()[0])});
    t.eq(t.state.distance, 1, "adjacent");
    t.eq(t.state.reach, [true, 0], "longer weapon, no bonus");
});

// The save is written as Reforged alone would: the perk in the bro's tree and learned
test("a saved reach perk is refunded and hidden", function (t) {
    local bro = t.roster()[0], id = "perk.rf_formidable_approach", name = bro.getName();
    bro.getPerkTree().addPerk(id, 1);
    bro.m.PerkPoints = 1;
    t.eq(bro.unlockPerk(id), true, "learned");
    local tier = bro.getPerkTier(), spent = bro.getPerkPointsSpent();
    t.save("reach_perk");
    yield t.load("reach_perk");
    bro = ::Tales.byName(name);
    t.eq(bro.getSkills().hasSkill(id), false, "learned");
    t.eq(bro.getPerkTree().hasPerk(id), false, "in the tree");
    t.eq([bro.getPerkPoints(), bro.getPerkPointsSpent(), bro.getPerkTier()],
        [1, spent - 1, tier - 1], "points, spent, tier");
});
