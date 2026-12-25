// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_reforged stdlib@dev

local names = ["glorious_resolve_trait" "glorious_endurance_trait" "glorious_quickness_trait"];

// Hires with all percent rolls being the given one
local function hire(_background, _percent, _pick = 0) {
    local rand = ::Math.rand;
    ::Math.rand = function (...) {
        if (vargv.len() == 0) return rand();
        if (vargv[0] == 1 && vargv[1] == 100) return _percent;
        if (vargv[0] == 0 && vargv[1] == 2) return _pick;
        return rand(vargv[0], vargv[1]);
    }
    local bro = ::Tales.recruit(_background);
    ::Math.rand = rand;
    return bro;
}

local glorious = @(_bro) _bro.getSkills().m.Skills
    .filter(@(_, s) s.getID() == "trait.glorious").map(@(s) s.ClassName);

test("some gladiators for hire have a glorious trait", function (t) {
    foreach (i, name in names)
        t.eq(glorious(hire("gladiator_background", 15, i)), [name]);
    t.eq(glorious(hire("gladiator_background", 16)), []);
});

test("others don't", function (t) {
    t.eq(glorious(hire("farmhand_background", 15)), []);
});

test("the origin's gladiators only have the trait the origin gives", function (t) {
    local bro = hire("gladiator_origin_background", 15);
    t.eq(glorious(bro), []);
    bro.getSkills().add(::new("scripts/skills/traits/glorious_quickness_trait"));
    t.eq(glorious(bro), ["glorious_quickness_trait"]);
});

test("only the origin's gladiators are told to be bound to the company", function (t) {
    foreach (name in names) {
        local bro = ::Tales.recruit("gladiator_origin_background");
        local trait = ::new("scripts/skills/traits/" + name), full = trait.getDescription();
        bro.getSkills().add(trait);
        t.eq(trait.getDescription(), full.slice(0, full.find(".") + 1), name);
        bro.getFlags().set("IsPlayerCharacter", true);
        t.eq(trait.getDescription(), full, name);
    }
});
