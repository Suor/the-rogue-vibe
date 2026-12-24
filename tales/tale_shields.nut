// mode: campaign seed=bbtest-battle
// mods: mod_reforged mod_vibe@dev stdlib@dev

local function stats(_script) {
    local m = ::new("scripts/items/shields/" + _script).m;
    return [m.Condition, m.ConditionMax, m.MeleeDefense, m.RangedDefense, m.StaminaModifier];
}

test("shields have vanilla stats", function (t) {
    t.eq(stats("kite_shield"), [48, 48, 15, 25, -16], "kite");
    t.eq(stats("greenskins/orc_heavy_shield"), [72, 72, 15, 15, -22], "orc heavy");
    t.eq(stats("oriental/metal_round_shield"), [60, 60, 18, 18, -18], "sipar");
    t.eq(stats("oriental/southern_light_shield"), [18, 18, 15, 20, -10], "adarga");
    t.eq(stats("special/craftable_lindwurm_shield"), [64, 64, 17, 25, -14], "lindwurm");
    t.eq(stats("rf_draugr/rf_draugr_round_shield"), [24, 24, 18, 18, -15], "barrowkin");
});

test("a named shield rolls from vanilla stats", function (t) {
    for (local i = 0; i < 20; i++) {
        local max = ::new("scripts/items/shields/named/named_dragon_shield").m.ConditionMax;
        t.ok(max >= 48 && max <= 77, "condition " + max);
    }
});

test("fatigue doesn't lower shield defense", function (t) {
    local bro = t.roster()[0];
    local shield = ::new("scripts/items/shields/kite_shield");
    ::Tales.equip(bro, shield);
    bro.setFatigue(bro.getFatigueMax());
    t.eq([shield.getMeleeDefense(), shield.getRangedDefense()], [15, 25]);
});

test("Shield Expert halves damage to the shield", function (t) {
    local bro = t.roster()[0];
    local shield = ::new("scripts/items/shields/kite_shield");
    ::Tales.equip(bro, shield);
    shield.applyShieldDamage(13);
    t.eq(shield.m.Condition, 35.0, "without the perk");
    bro.getSkills().add(::new("scripts/skills/perks/perk_shield_expert"));
    shield.applyShieldDamage(13);
    t.eq(shield.m.Condition, 28.0, "with it");
});

test("axe mastery gives no Hook Shield, Split Shield is back", function (t) {
    local bro = t.roster()[0];
    ::Tales.equip(bro, "scripts/items/weapons/hand_axe");
    bro.getSkills().add(::new("scripts/skills/perks/perk_mastery_axe"));
    bro.getSkills().update();
    t.eq(bro.getSkills().hasSkill("actives.rf_hook_shield"), false, "hook shield");
    t.eq(bro.getSkills().hasSkill("actives.rf_bearded_blade"), true, "bearded blade");
    local split = bro.getSkills().getSkillByID("actives.split_shield");
    t.eq(split.getName(), "Split Shield");
    local damage = split.getTooltip().filter(@(_, e) e.id == 7)[0].text;
    t.eq(damage, "Inflicts [color=" + ::Const.UI.Color.DamageValue
        + "]18[/color] damage to shields");
});

// The condition is as Reforged alone would save it
test("a named shield from a Reforged save gets vanilla condition", function (t) {
    local shield = ::new("scripts/items/shields/named/named_dragon_shield");
    local id = shield.getID();
    shield.m.ConditionMax = 200;
    shield.m.Condition = 100;
    ::World.Assets.getStash().add(shield);
    t.save("named_shield");
    yield t.load("named_shield");
    shield = ::World.Assets.getStash().getItemByID(id).item;
    t.ok(shield.m.ConditionMax >= 48 && shield.m.ConditionMax <= 77,
        "max " + shield.m.ConditionMax);
    t.eq(shield.m.Condition, ::Math.ceil(shield.m.ConditionMax / 2.0), "still half worn");
});

test("a thrown spear doesn't tire the shield bearer", function (t) {
    t.eq(::new("scripts/skills/actives/throw_spear_skill").m.FatigueDamage, 0);
});
