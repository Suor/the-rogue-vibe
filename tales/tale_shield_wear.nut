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

::__wearCases <- [
    ["militia_spear", false, false, 2],
    ["pike", false, false, 4],
    ["woodcutters_axe", false, false, 4],
    ["woodcutters_axe", true, false, 6],
    ["hatchet", true, false, 3],
    ["militia_spear", false, true, 1],
    ["pike", false, true, 2],
    ["short_bow", false, false, 1],
    ["short_bow", false, true, 1],
    ["heavy_crossbow", false, false, 2],
    ["oriental/composite_bow", false, false, 2],
    ["greenskins/goblin_crossbow", false, false, 2]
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
