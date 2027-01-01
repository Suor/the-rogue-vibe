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

test("Reach Advantage is in place of Sweeping Strikes, in saved campaigns too", function (t) {
    local power = ::DynamicPerks.PerkGroups.findById("pg.rf_power"), id = "perk.reach_advantage";
    t.eq(power.getTree(), [["perk.crippling_strikes"], ["perk.rf_vigorous_assault"],
        ["perk.rotation"], [], [id], [], []]);

    // As saved before it was there
    local names = [], roster = t.roster();
    foreach (i, bro in roster.slice(0, 2)) {
        local tree = bro.getPerkTree();
        foreach (perk in ["perk.crippling_strikes", "perk.rf_vigorous_assault", "perk.rotation"])
            if (tree.hasPerk(perk)) tree.removePerk(perk);
        if (i == 0) tree.addPerkGroup("pg.rf_power");
        if (tree.hasPerk(id)) tree.removePerk(id);
        names.push(bro.getName());
    }
    t.save("power");
    yield t.load("power");
    local trees = names.map(@(name) ::Tales.byName(name).getPerkTree());
    t.eq(trees.map(@(tree) tree.hasPerk(id)), [true, false], "the group, no group");
    t.eq([trees[0].getPerkTier(id), trees[0].hasPerkGroup("pg.rf_power")], [5, true]);
});

test("Reach Advantage works", function (t) {
    local bro = t.roster()[0], id = "perk.reach_advantage";
    if (!bro.getPerkTree().hasPerk(id)) bro.getPerkTree().addPerk(id, 5);
    bro.m.PerkPoints = 1;
    t.eq(bro.unlockPerk(id), true, "learned");
    ::Tales.equip(bro, "scripts/items/weapons/greatsword");
    bro.getSkills().update();
    local perk = bro.getSkills().getSkillByID(id), defense = @() bro.getCurrentProperties()
        .getMeleeDefense();
    local before = defense();
    for (local i = 1; i <= 6; i++) perk.onTargetHit(null, null, 0, 0, 0);
    bro.getSkills().update();
    t.eq(defense() - before, 25, "up to 5 stacks");
});

test("a blow stopped by a shield adds to Reach Advantage", function (t) {
    ::Tales.toughen();
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local bro = t.roster()[0], enemy = ::Tales.hostiles()[0], skills = bro.getSkills();
        skills.removeByID("perk.reach_advantage");
        skills.add(::new("scripts/skills/perks/perk_reach_advantage"));
        ::Tales.equip(enemy, "scripts/items/shields/kite_shield");
        local block = function (_weapon) {
            ::Tales.equip(bro, "scripts/items/weapons/" + _weapon);
            skills.update();
            local skill = ::Tales.attack(bro), before = bro.getCurrentProperties().MeleeDefense;
            skill.onShieldHit({Skill = skill, User = bro, TargetEntity = enemy,
                               Shield = enemy.getOffhandItem()});
            skills.update();
            return bro.getCurrentProperties().MeleeDefense - before;
        }
        t.state.got <- [block("greatsword"), block("greatsword"), block("arming_sword")];
        ::Tales.killAll();
    }])});
    t.eq(t.state.got, [5, 5, 0], "two-handed twice, one-handed");
    local text = ::Const.Perks.LookupMap["perk.reach_advantage"].Tooltip;
    local line = "\n• A blow stopped by a shield counts as a hit.";
    t.eq(text.slice(-line.len()), line);
});

test("big beasts, draugr and tiny bros don't pay for reach", function (t) {
    local stats = ["Lindwurm" "Unhold" "UnholdBog" "UnholdFrost" "RF_DraugrThrall"
        "RF_DraugrWarrior" "RF_DraugrHuskarl" "RF_DraugrHero" "RF_DraugrShaman"
    ].map(function (name) {
        local actor = ::Const.Tactical.Actor[name];
        return [actor.MeleeSkill, actor.MeleeDefense];
    });
    t.eq(stats, [[75, 10], [70, 10], [70, 10], [75, 10], [65, 10],
        [75, 15], [85, 25], [95, 35], [60, 10]]);

    local bro = t.roster()[0], skills = bro.getSkills();
    skills.removeByID("trait.tiny");
    skills.update();
    local before = bro.getCurrentProperties().MeleeDamageMult;
    local tiny = ::new("scripts/skills/traits/tiny_trait");
    skills.add(tiny);
    skills.update();
    t.near(bro.getCurrentProperties().MeleeDamageMult / before, 0.85, 0.001);
    local text = tiny.getTooltip().filter(@(_, e) e.id == 12)[0].text;
    t.eq(text, ::MSU.Text.colorNegative("15%") + " less melee damage");
});
