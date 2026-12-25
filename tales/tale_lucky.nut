// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev backgroundBonuses==1.16.1 stdlib@dev

local all = @(_value) array(::Const.Attributes.COUNT, _value);
local best = @() ::Const.AttributesLevelUp.map(@(a) a.Max + 1);

local function hire(_isLucky) {
    local bro = ::Tales.hire("gambler_background");
    bro.getSkills().removeByID("trait.lucky");
    if (_isLucky) bro.getSkills().add(::new("scripts/skills/traits/lucky_trait"));
    return bro;
}

// Attribute increases a gambler gets when the dice fall as given
local function levelUp(_bro, _dice) {
    _bro.m.Level = 2;
    _bro.m.LevelUps = 1;
    _bro.m.Talents = all(0);
    _bro.m.Attributes = all(2).map(@(v) [v, v]);

    local rand = ::Math.rand, dice = clone _dice;
    ::Math.rand = @(_min, _max) dice.remove(0);
    _bro.getBackground().onUpdateLevel();
    ::Math.rand = rand;
    return {
        next = _bro.m.Attributes.map(@(a) a[0])
        later = _bro.m.Attributes.map(@(a) a[1])
        unused = dice.len()
    };
}

test("a lucky gambler takes the best of two dice", function (t) {
    local bro = hire(true);
    local got = @(_next) {next = _next, later = all(2), unused = 0};
    t.eq(levelUp(bro, [1, 6]), got(best()), "1, 6");
    t.eq(levelUp(bro, [6, 1]), got(best()), "6, 1");
    t.eq(levelUp(bro, [1, 3]), got(all(2)), "1, 3");
    t.eq(levelUp(bro, [3, 1]), got(all(2)), "3, 1");
    t.eq(levelUp(bro, [1, 1]), got(all(1)), "1, 1");
});

test("a gambler without luck rolls once", function (t) {
    t.eq(levelUp(hire(false), [1, 6]), {next = all(1), later = all(2), unused = 1});
});

test("the lucky trait tells of better chances", function (t) {
    local lucky = hire(true).getSkills().getSkillByID("trait.lucky");
    t.eq(lucky.getTooltip().top().text, "Better chances here and there");
});
