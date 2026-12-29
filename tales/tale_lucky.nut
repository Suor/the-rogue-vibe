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

// Calls it with percent rolls being the given ones, the last goes for the rest too
local function rolling(_percents, _func) {
    local rand = ::Math.rand, rolls = clone _percents;
    ::Math.rand = function (...) {
        if (vargv.len() == 0) return rand();
        if (vargv[0] != 1 || vargv[1] != 100) return rand(vargv[0], vargv[1]);
        return rolls.len() > 1 ? rolls.remove(0) : rolls[0];
    }
    _func();
    ::Math.rand = rand;
}

// "Lucky!" lines of the combat log, written while it runs
local function luckyLines(_func) {
    local usual = ::Tactical.EventLog, lines = [];
    local log = function (_text) {
        if (_text.find("Lucky!") != null) lines.push(_text);
    }
    ::Tactical.EventLog = {log = log, logEx = log};
    _func();
    ::Tactical.EventLog = usual;
    return lines;
}

test("luck saves from a quarter of deaths and says so", function (t) {
    ::Tales.toughen();
    local cases = t.state.cases <- [
        // traits, rolls: luck and then usual, survives, thanks to luck
        [["lucky"], [25, 100], true, true],
        [["lucky"], [26, 33], true, false],
        [["lucky"], [26, 34], false, false],
        [["lucky" "survivor"], [25, 100], true, true],
        [["lucky" "survivor"], [26, 89], true, false],
        [["lucky" "survivor"], [26, 90], false, false],
        [[], [33], true, false],
        [[], [34], false, false]
    ];
    t.state.bros <- cases.map(function (c) {
        local bro = ::Tales.hire();
        foreach (trait in ["lucky" "survivor"]) bro.getSkills().removeByID("trait." + trait);
        foreach (trait in c[0])
            bro.getSkills().add(::new("scripts/skills/traits/" + trait + "_trait"));
        return bro;
    });
    // The battle hangs if the one whose turn it is dies before others
    local first = t.roster()[0];
    first.getBaseProperties().Initiative += 5000; // Some start with +1000
    first.getSkills().update();
    t.state.got <- [];
    t.state.expected <- [];
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        foreach (i, bro in t.state.bros) {
            local c = t.state.cases[i], id = bro.getID();
            local line = "Lucky! " + ::Const.UI.getColorizedEntityName(bro) + " cheats death";
            local none = ::Const.FatalityType.None;
            local lines = luckyLines(@() rolling(c[1], @() bro.kill(null, null, none, true)));
            local isSaved = false;
            foreach (other in ::Tactical.getSurvivorRoster().getAll())
                if (other.getID() == id) isSaved = true;
            t.state.got.push([isSaved, lines]);
            t.state.expected.push([c[2], c[3] ? [line] : []]);
        }
    }], @() null)});
    t.eq(t.state.got, t.state.expected);
});

test("a lucky killer gets extra loot from beasts and says so", function (t) {
    ::Tales.toughen();
    local lucky = hire(true), plain = hire(false);
    ::Tales.toughen([lucky, plain]);
    local line = "Lucky! " + ::Const.UI.getColorizedEntityName(lucky) + " gets extra loot";
    t.state.kills <- [[lucky, 25], [lucky, 26], [plain, 25]];
    t.state.got <- [];
    local wolf = @() ::Tales.unit("Direwolf", "enemies/direwolf");
    yield t.battle({entities = [wolf(), wolf(), wolf()], player = ::Tales.scripted([function (t) {
        foreach (i, wolf in ::Tales.hostiles()) {
            local killer = t.state.kills[i][0], roll = t.state.kills[i][1], tile = wolf.getTile();
            local kill = @() wolf.kill(killer, ::Tales.attack(killer));
            local lines = luckyLines(@() rolling([roll], kill));
            local pelts = tile.Items.filter(@(_, e) e.getID() == "misc.werewolf_pelt").len();
            t.state.got.push([pelts, lines]);
        }
        t.state.after <- ::World.Assets.getExtraLootChance();
    }], @() null)});
    t.eq([t.state.got, t.state.after], [[[2, [line]], [1, []], [1, []]], 0]);
});

local function luckyHover(_uiItem) {
    return ::TooltipEvents.tactical_queryUIItemTooltipData(null, _uiItem.id,
            "tactical-combat-result-screen.found-loot")
        .filter(@(_, e) "text" in e && e.text.find("Lucky!") == 0).map(@(e) e.text);
}

// What the company finds after a battle ending this way: [the loot, the results' subtitle,
// what the loot screen marks as found by the lucky and says of it on hover]
local function finds(_bros, _percents, _result = "EnemyDestroyed", _props = {}) {
    local state = ::Tactical.State, entities = ::Tactical.Entities;
    local usual = entities.m.CombatResult, props = state.m.StrategicProperties;
    entities.m.CombatResult = ::Const.Tactical.CombatResult[_result];
    state.m.StrategicProperties = clone props;
    foreach (key, value in _props) state.m.StrategicProperties[key] <- value;
    state.m.CombatResultRoster = _bros;
    state.m.CombatResultLoot.clear();
    rolling(_percents, @() state.gatherLoot());
    local ret = [
        state.m.CombatResultLoot.getItems().filter(@(_, e) e != null)
        state.m.TacticalCombatResultScreen.onQueryCombatInformation().subTitle
        ::UIDataHelper.convertCombatResultLootToUIData()
            .filter(@(_, e) e != null && "vibeLucky" in e).map(luckyHover)
    ];
    state.m.CombatResultLoot.clear();
    state.m.StrategicProperties = props;
    entities.m.CombatResult = usual;
    return ret;
}

test("a lucky one finds something after a won battle", function (t) {
    ::Tales.toughen();
    t.state.lucky <- hire(true);
    t.state.plain <- hire(false);
    ::Tales.toughen([t.state.lucky, t.state.plain]);
    t.state.got <- {};
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local lucky = t.state.lucky, plain = t.state.plain, got = t.state.got;
        local name = lucky.getNameOnly();
        local count = @(_finds) _finds[0].len();
        local range = @(_finds) _finds[0].map(@(e) e.getValue());

        local usual = finds([plain], [1]);
        got.plain <- count(usual);
        got.unlucky <- count(finds([lucky], [26]));
        got.arena <- count(finds([lucky], [1], "EnemyDestroyed", {IsArenaMode = true}));
        got.noLoot <- count(finds([lucky], [1], "EnemyDestroyed", {IsLootingProhibited = true}));
        got.lost <- count(finds([lucky], [1], "PlayerRetreated"));

        local found = finds([lucky, plain], [25, 1]);
        got.found <- found[0].len();
        got.subTitle <- found[1] == usual[1];
        got.marked <- found[2];
        got.expected <- [["Lucky! " + name + " found this"]];
        got.unmarked <- usual[2];

        // Every tier, over many finds: the least and the most value
        foreach (tier, roll in {junk = 75, decent = 95, treasure = 96}) {
            local values = [];
            for (local i = 0; i < 200; i++) values.extend(range(finds([lucky], [25, roll])));
            values.sort();
            got[tier] <- [values.len(), values[0], values.top()];
        }
    }], @() null)});
    local got = t.state.got;
    t.eq([got.junk[0], got.junk[2] <= 200], [200, true], "junk is cheap");
    t.eq([got.decent[0], got.decent[1] >= 200, got.decent[2] <= 400], [200, true, true]);
    t.eq([got.treasure[0], got.treasure[1] >= 750], [200, true]);
    foreach (tier in ["junk" "decent" "treasure"]) delete got[tier];
    t.eq(got.marked, delete got.expected);
    delete got.marked;
    t.eq(got, {
        plain = 0, unlucky = 0, arena = 0, noLoot = 0, lost = 0
        found = 1, subTitle = true, unmarked = []
    });
});

test("the lucky trait tells of better chances", function (t) {
    local lucky = hire(true).getSkills().getSkillByID("trait.lucky");
    t.eq(lucky.getTooltip().top().text, "Better chances here and there");
});
