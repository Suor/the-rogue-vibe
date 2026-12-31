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

// In the company colors as painted by a paint set, or another variant
local function painted(_script, _ours) {
    local shield = ::new("scripts/items/shields/" + _script);
    if (_ours) shield.onPaintInCompanyColors(); else shield.setVariant(1);
    return shield;
}

test("a shield in the company colors gives 5 resolve and costs a bit more", function (t) {
    local bro = t.roster()[0];
    local bare = bro.getBravery();
    foreach (script, value in {wooden_shield = 110, kite_shield = 220, heater_shield = 275}) {
        local plain = painted(script, false), ours = painted(script, true);
        ::Tales.equip(bro, plain);
        t.eq([bro.getBravery() - bare, plain.getValue()], [0, plain.m.Value], script);
        ::Tales.equip(bro, ours);
        t.eq([bro.getBravery() - bare, ours.getValue()], [5, value], script + " in our colors");
    }
    bro.getItems().unequip(bro.getItems().getItemAtSlot(::Const.ItemSlot.Offhand));
    t.eq(bro.getBravery(), bare, "taken off");
});

test("the tooltip tells of the company colors", function (t) {
    local told = @(_shield) _shield.getTooltip()
        .filter(@(_, e) "icon" in e && e.icon == "ui/icons/bravery.png").map(@(e) e.text);
    t.eq(told(painted("kite_shield", true)),
        [::MSU.Text.colorPositive("+5") + " Resolve for the company colors"]);
    t.eq(told(painted("kite_shield", false)), []);
    t.eq(told(::new("scripts/items/shields/named/named_dragon_shield")), []);
});

test("another banner makes other colors ours", function (t) {
    local shield = painted("kite_shield", true), banner = ::World.Assets.getBannerID();
    ::World.Assets.m.BannerID = banner == 1 ? 2 : 1;
    t.eq(shield.getValue(), 200);
    shield.onPaintInCompanyColors();
    t.eq(shield.getValue(), 220);
    ::World.Assets.m.BannerID = banner;
});

test("asking for the company colors draws nothing", function (t) {
    local banner = ::World.Assets.getBannerID();
    local function drawn(_shield) {
        ::Math.seedRandom(1);
        if (_shield != null) _shield.getValue();
        return ::Math.rand(1, 1000000);
    }
    local want = drawn(null);
    foreach (script in ["wooden_shield", "kite_shield", "heater_shield"]) {
        local shield = painted(script, true), variant = shield.m.Variant, sprite = shield.m.Sprite;
        // No other test asks for it, so not in the cache
        ::World.Assets.m.BannerID = 9;
        t.eq(drawn(shield), want, script);
        t.eq([shield.m.Variant, shield.m.Sprite], [variant, sprite], script + " isn't repainted");
        ::World.Assets.m.BannerID = banner;
    }
});

test("the resolve for the company colors stays after a load", function (t) {
    local bro = t.roster()[0], name = bro.getName();
    ::Tales.equip(bro, painted("kite_shield", true));
    local bravery = bro.getBravery();
    t.save("colors");
    yield t.load("colors");
    t.eq(::Tales.byName(name).getBravery(), bravery);
});
