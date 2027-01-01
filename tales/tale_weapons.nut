// mode: campaign seed=bbtest-battle
// matrix: reforged, reforged_093, hardened
// mods: mod_vibe@dev stdlib@dev
//       reforged: mod_reforged
//       reforged_093: mod_reforged@sha:9ae6f9ddfdd8
//       hardened: mod_reforged mod_hardened

// Swords and spears are more precise, a master of spears has no free attack,
// King of all Weapons is worth it for the skilled

local hardened = ::Hooks.hasMod("mod_hardened");

// What the attacks of a weapon add to Melee Skill
::__precision <- function (_bro, _enemy, _weapon) {
    ::Tales.equip(_bro, "scripts/items/weapons/" + _weapon);
    _bro.getSkills().update();
    local got = {};
    foreach (skill in _bro.getMainhandItem().m.SkillPtrs) {
        if (!skill.isAttack()) continue;
        local name = split(skill.getID(), ".").top();
        if (["thrust" "slash" "gash" "bash"].find(name) == null) continue;
        got[name] <- _bro.getSkills().buildPropertiesForUse(skill, _enemy).MeleeSkill
            - _bro.getCurrentProperties().MeleeSkill;
    }
    return got;
}

test("precision of swords and spears", function (t) {
    t.state.freeAP <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local bro = t.roster()[0], enemy = ::Tales.hostiles()[0], skills = bro.getSkills();
        local weapons = ["fighting_spear" "noble_sword" "oriental/saif" "bludgeon"];
        skills.removeByID("perk.mastery.spear");
        t.state.usual <- weapons.map(@(name) ::__precision(bro, enemy, name));

        local mastery = ::new("scripts/skills/perks/perk_mastery_spear");
        skills.add(mastery);
        t.state.master <- ::__precision(bro, enemy, "fighting_spear");
        skills.onTurnStart();
        skills.update();
        t.state.cost <- ::Tales.attack(bro).getActionPointCost();
        ::Tales.killAll();
    }])});
    t.eq(t.state.usual, hardened
        ? [{thrust = 10}, {slash = 10}, {slash = 10, gash = 0}, {bash = 0}]
        : [{thrust = 20}, {slash = 10}, {slash = 10, gash = 10}, {bash = 0}]);
    t.eq(t.state.master, {thrust = 20}, "with the mastery");
    t.eq(t.state.cost, 4, "no free attack");
});

test("the skill and the perk tell of it", function (t) {
    local bro = t.roster()[0];
    ::Tales.equip(bro, "scripts/items/weapons/fighting_spear");
    bro.getSkills().update();
    local line = ::Tales.attack(bro).getTooltip().filter(
        @(_, e) "icon" in e && e.icon == "ui/icons/hitchance.png")[0].text;
    t.eq(line.find(hardened ? "+10%" : "+20%") != null, true, line);
    local text = ::Const.Perks.LookupMap["perk.mastery.spear"].Tooltip;
    t.eq(split(text, "\n").filter(@(_, line) line.find("•") == 0).len(), 3, text);
    t.eq(text.slice(-14) == "chance to hit.", hardened, text);
});

if (!::Tales.factor("hardened")) test("King of all Weapons finds weak armor by skill over 50",
        function (t) {
    local bro = t.roster()[0];
    ::Tales.equip(bro, "scripts/items/weapons/fighting_spear");
    local king = ::new("scripts/skills/perks/perk_rf_king_of_all_weapons");
    bro.getSkills().add(king);
    local chances = [40 55 90].map(function (skill) {
        bro.getBaseProperties().MeleeSkill = skill;
        bro.getSkills().update();
        return king.getChance();
    });
    t.eq(chances, [0 5 40]);
    local text = ::Const.Perks.LookupMap["perk.rf_king_of_all_weapons"].Tooltip;
    t.eq(text.find("66%"), null, text);
    t.eq(text.find("minus " + ::MSU.Text.colorPositive("50")) != null, true, text);
});

if (!::Tales.factor("hardened")) test("Half Swording has a price", function (t) {
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local bro = t.roster()[0], enemy = ::Tales.hostiles()[0], skills = bro.getSkills();
        skills.removeByID("perk.mastery.dagger");
        skills.add(::new("scripts/skills/perks/perk_rf_swordmaster_versatile_swordsman"));
        local measure = function (_weapon) {
            local offhand = bro.getOffhandItem();
            if (offhand != null) bro.getItems().unequip(offhand);
            ::Tales.equip(bro, "scripts/items/weapons/" + _weapon);
            local stance = skills.getSkillByID("actives.rf_swordmaster_stance_half_swording");
            if (_weapon != "dagger") stance.toggleOn();
            skills.update();
            return ["actives.stab" "actives.puncture"].map(function (id) {
                local skill = skills.getSkillByID(id);
                return [skill.getActionPointCost(),
                    skills.buildPropertiesForUse(skill, enemy).MeleeSkill
                        - bro.getCurrentProperties().MeleeSkill];
            });
        }
        local weapons = ["greatsword" "noble_sword" "dagger"];
        t.state.got <- weapons.map(measure);
        skills.add(::new("scripts/skills/perks/perk_mastery_dagger"));
        t.state.master <- measure("greatsword");
        t.state.lines <- skills.getSkillByID("actives.rf_swordmaster_stance_half_swording")
            .getTooltip().filter(@(_, e) e.id == 12 || e.id == 13).len();
        ::Tales.killAll();
    }])});
    t.eq(t.state.got, [[[4, 0], [6, -15]], [[4, -10], [4, -25]], [[4, 0], [4, -15]]]);
    t.eq(t.state.master[1], [5, -15], "still once a turn with the mastery of daggers");
    t.eq(t.state.lines, 2);
});
