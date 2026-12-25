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

test("a lucky gambler sometimes takes the best of two dice", function (t) {
    local bro = hire(true);
    local got = @(_next, _unused = 0) {next = _next, later = all(2), unused = _unused};
    t.eq(levelUp(bro, [33, 1, 6]), got(best()), "1, 6");
    t.eq(levelUp(bro, [33, 6, 1]), got(best()), "6, 1");
    t.eq(levelUp(bro, [33, 1, 3]), got(all(2)), "1, 3");
    t.eq(levelUp(bro, [33, 1, 1]), got(all(1)), "1, 1");
    t.eq(levelUp(bro, [34, 1, 6]), got(all(1), 1), "no luck this time");
});

test("a gambler without luck rolls once", function (t) {
    t.eq(levelUp(hire(false), [1, 6]), {next = all(1), later = all(2), unused = 1});
});

// Calls it with every percent roll being the given one
local function rolling(_percent, _func) {
    local rand = ::Math.rand;
    ::Math.rand = function (...) {
        if (vargv.len() == 0) return rand();
        return vargv[0] == 1 && vargv[1] == 100 ? _percent : rand(vargv[0], vargv[1]);
    }
    _func();
    ::Math.rand = rand;
}

test("a lucky one survives a quarter of deaths", function (t) {
    ::Tales.toughen();
    local cases = t.state.cases <- [
        // traits, roll, survives
        [[], 33, true], [[], 34, false],
        [["lucky"], 49, true], [["lucky"], 50, false],
        [["survivor"], 89, true], [["survivor"], 90, false],
        [["lucky" "survivor"], 92, true], [["lucky" "survivor"], 93, false]
    ];
    t.state.bros <- cases.map(function (c) {
        local bro = ::Tales.hire();
        foreach (trait in ["lucky" "survivor"]) bro.getSkills().removeByID("trait." + trait);
        foreach (trait in c[0])
            bro.getSkills().add(::new("scripts/skills/traits/" + trait + "_trait"));
        return bro;
    });
    t.state.survived <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        foreach (i, bro in t.state.bros) {
            local id = bro.getID();
            rolling(t.state.cases[i][1], @() bro.kill(null, null, ::Const.FatalityType.None, true));
            local isSaved = false;
            foreach (other in ::Tactical.getSurvivorRoster().getAll())
                if (other.getID() == id) isSaved = true;
            t.state.survived.push(isSaved);
        }
    }], @() null)});
    t.eq(t.state.survived, t.state.cases.map(@(c) c[2]));
});

test("a lucky killer gets extra loot from beasts", function (t) {
    ::Tales.toughen();
    local lucky = hire(true), plain = hire(false);
    ::Tales.toughen([lucky, plain]);
    t.state.kills <- [[lucky, 25], [lucky, 26], [plain, 25]];
    t.state.pelts <- [];
    local wolf = @() ::Tales.unit("Direwolf", "enemies/direwolf");
    yield t.battle({entities = [wolf(), wolf(), wolf()], player = ::Tales.scripted([function (t) {
        foreach (i, wolf in ::Tales.hostiles()) {
            local killer = t.state.kills[i][0], tile = wolf.getTile();
            rolling(t.state.kills[i][1], @() wolf.kill(killer, ::Tales.attack(killer)));
            t.state.pelts.push(tile.Items.filter(@(_, e) e.getID() == "misc.werewolf_pelt").len());
        }
        t.state.after <- ::World.Assets.getExtraLootChance();
    }], @() null)});
    t.eq([t.state.pelts, t.state.after], [[2, 1, 1], 0]);
});

test("the lucky trait tells of better chances", function (t) {
    local lucky = hire(true).getSkills().getSkillByID("trait.lucky");
    t.eq(lucky.getTooltip().top().text, "Better chances here and there");
});
