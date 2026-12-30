// mode: campaign seed=bbtest-battle
// matrix: ours, studio, hardened, no_perma
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
//       ours: mod_perma_hackflow@dev
//       studio: mod_perma_hackflow@dev mod_bro_studio@dev
//       hardened: mod_perma_hackflow@dev mod_hardened

// Recruits are the same with Bro Studio and without it

local Trait = ::Const.SkillType.Trait, Permanent = ::Const.SkillType.PermanentInjury;
local traits = @(_bro) _bro.getSkills().getAllSkillsOfType(Trait).filter(@(_, s)
    ::isKindOf(s, "character_trait") && !s.isType(::Const.SkillType.Background)
    && !s.isType(Permanent)).len();
local isInjured = @(_bro) _bro.getSkills().hasSkillOfType(Permanent);

// [talents, traits, injured] on average
local function measure(_num) {
    local talents = 0.0, traitsNum = 0.0, injured = 0.0;
    for (local i = 0; i < _num; i++) {
        local bro = ::Tales.recruit("farmhand_background");
        talents += ::Tales.talentCount(bro);
        traitsNum += traits(bro);
        if (isInjured(bro)) injured++;
    }
    return [talents / _num, traitsNum / _num, injured / _num];
}
local near = @(_got, _want, _by) ::fabs(_got - _want) <= _by;

test("a recruit has a trait more, sometimes a talent more or an injury", function (t) {
    ::Vibe.setModes(true, true);
    local got = measure(600);
    // 60% for the 4th talent, Reforged gives 2 traits
    t.ok(near(got[0], 3.6, 0.1), "talents " + got[0]);
    t.ok(got[1] == 3, "traits " + got[1]);
    local injured = ::Hooks.hasMod("mod_perma_hackflow") ? 0.05 : 0.0;
    t.ok(near(got[2], injured, injured * 0.7), "injured " + got[2]);
});

test("without auto-battle talents are 3", function (t) {
    ::Vibe.setModes(false, true);
    t.eq(measure(60)[0], 3.0);
    ::Vibe.setModes(true, true);
});

test("an injured one is cheaper", function (t) {
    local bro = ::Tales.recruit("farmhand_background");
    foreach (s in bro.getSkills().getAllSkillsOfType(Permanent)) s.removeSelf();
    bro.getSkills().update();
    local cost = bro.getHiringCost();
    bro.getSkills().add(::new("scripts/skills/injury_permanent/missing_finger_injury"));
    t.eq(bro.getHiringCost(), ::Math.ceil(cost * 0.7));
});

test("an origin's bros have a trait more, their own talents and no injuries", function (t) {
    foreach (bro in t.roster()) {
        t.ok(traits(bro) >= 1, bro.getName() + " has a trait");
        t.eq([::Tales.talentCount(bro) <= 3, isInjured(bro)], [true, false], bro.getName());
    }
});
