// mode: campaign seed=bbtest-battle
// matrix: reforged, hardened
// mods: mod_vibe@dev mod_reforged stdlib@dev
//       hardened: mod_hardened

// What a blocked hit takes off a shield
::__wear <- function (_user, _target, _weapon, _axeMastery, _expert, _condition = 48) {
    local shield = ::new("scripts/items/shields/kite_shield");
    ::Tales.equip(_target, shield);
    shield.setCondition(_condition);
    ::Tales.equip(_user, "scripts/items/weapons/" + _weapon);
    foreach (p in [[_user, "mastery.axe", "mastery_axe", _axeMastery],
                   [_target, "shield_expert", "shield_expert", _expert]]) {
        p[0].getSkills().removeByID("perk." + p[1]);
        if (p[3]) p[0].getSkills().add(::new("scripts/skills/perks/perk_" + p[2]));
        p[0].getSkills().update();
    }
    local skill = ::Tales.attack(_user), before = shield.getCondition();
    skill.onShieldHit({Shield = shield, User = _user, TargetEntity = _target, Skill = skill});
    return before - shield.getCondition();
}

// Hardened lowers armor damage of these
local strong = ::Tales.factor("hardened") ? 1 : 2;
::__wearCases <- [
    ["dagger", false, false, 1],
    ["militia_spear", false, false, 2],
    ["pike", false, false, 4],
    ["hatchet", false, false, 2],
    ["hatchet", true, false, 3],
    ["hand_axe", false, false, 3],
    ["hand_axe", true, false, 5],
    ["greenskins/orc_axe", false, false, 4],
    ["greenskins/orc_axe", true, false, 6],
    ["woodcutters_axe", false, false, 4],
    ["woodcutters_axe", true, false, 6],
    ["greenskins/orc_axe_2h", false, false, 4],
    ["militia_spear", false, true, 1],
    ["pike", false, true, 2],
    ["short_bow", false, false, 1],
    ["short_bow", false, true, 1],
    ["hunting_bow", false, false, 1],
    ["war_bow", false, false, strong],
    ["oriental/composite_bow", false, false, 2],
    ["light_crossbow", false, false, 1],
    ["crossbow", false, false, strong],
    ["heavy_crossbow", false, false, strong],
    ["greenskins/goblin_crossbow", false, false, 2],
    ["javelin", false, false, 1],
    ["greenskins/orc_javelin", false, false, 1],
    ["barbarians/heavy_javelin", false, false, 2],
    ["throwing_axe", false, false, 2],
    ["barbarians/heavy_throwing_axe", false, false, 2],
    ["greenskins/goblin_spiked_balls", false, false, 1],
    ["staff_sling", false, false, 1],
    ["oriental/handgonne", false, false, 1]
];

test("a blocked hit wears the shield by the weapon", function (t) {
    ::__wearGot <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function () {
        local user = ::World.getPlayerRoster().getAll()[0], target = ::Tales.hostiles()[0];
        foreach (c in ::__wearCases)
            ::__wearGot.push([c[0], c[1], c[2], ::__wear(user, target, c[0], c[1], c[2])]);
        ::Tales.killAll();
    }])});
    t.eq(::__wearGot, ::__wearCases);
});

// Beasts' own attacks go by damage, whatever weapon is in hands
::__biteCases <- [["hand_to_hand", 1], ["hand_to_hand_orc", 1], ["zombie_bite", 1],
    ["ghastly_touch", 1], ["wardog_bite", 1], ["hyena_bite_skill", 1], ["spider_bite_skill", 2],
    ["wolf_bite", 2], ["werewolf_bite", 2], ["serpent_bite_skill", 3],
    ["sweep_skill", 3], ["uproot_small_skill", 3], ["uproot_skill", 4], ["tail_slam_skill", 4],
    ["gorge_skill", 4]];

test("a beast wears the shield by its damage", function (t) {
    ::__biteGot <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function () {
        local user = ::World.getPlayerRoster().getAll()[0], target = ::Tales.hostiles()[0];
        local shield = ::new("scripts/items/shields/kite_shield"), items = user.getItems();
        ::Tales.equip(target, shield);
        items.unequip(items.getItemAtSlot(::Const.ItemSlot.Mainhand));
        // A bro's fists would add to a bite
        user.getSkills().removeByID("actives.hand_to_hand");
        target.getSkills().removeByID("perk.shield_expert");
        target.getSkills().update();
        foreach (c in ::__biteCases) {
            local skill = ::new("scripts/skills/actives/" + c[0]);
            user.getSkills().add(skill);
            user.getSkills().update();
            shield.setCondition(48);
            skill.onShieldHit({Shield = shield, User = user, TargetEntity = target,
                               Skill = skill});
            ::__biteGot.push([c[0], 48 - shield.getCondition()]);
            user.getSkills().remove(skill);
            user.getSkills().update();
        }
        ::Tales.killAll();
    }])});
    t.eq(::__biteGot, ::__biteCases);
});

test("the log tells what the shield lost", function (t) {
    ::__wearLog <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function () {
        local user = ::World.getPlayerRoster().getAll()[0], target = ::Tales.hostiles()[0];
        local eventLog = ::Tactical.EventLog, log = function (_text) { ::__wearLog.push(_text); };
        ::Tactical.EventLog = {log = log, logEx = log};
        ::__wear(user, target, "pike", false, false);
        ::__wear(user, target, "pike", false, false, 3);
        ::Tactical.EventLog = eventLog;
        local name = ::Const.UI.getColorizedEntityName;
        ::__wearSaid <- [name(user) + " has hit " + name(target) + "'s shield for 4 damage",
                         name(user) + " has destroyed " + name(target) + "'s shield"];
        ::Tales.killAll();
    }])});
    t.eq(::__wearLog, ::__wearSaid);
});
