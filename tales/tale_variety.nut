// mode: campaign seed=bbtest-battle fresh=1
// needs: worldgen
// matrix: reforged, hardened
// mods: mod_vibe@dev stdlib@dev
//       reforged: mod_reforged
//       hardened: mod_hardened

local V = @() ::Vibe.Variety;

// Nothing seen yet, by this or an earlier test
local function forget() {
    local pd = ::Vibe.msu.PersistentData;
    if (pd.hasFile(V().File)) pd.deleteFile(V().File);
    V().Data = null;
}

local function sorted(_a) {
    _a.sort();
    return _a;
}

test("a contract opened is remembered once, one only met in a town isn't", function (t) {
    forget();
    yield t.days(3, {quiet = true});
    local town;
    foreach (s in ::World.EntityManager.getSettlements())
        if (s.getContracts().len() > 0) { town = s; break; }
    town.onEnter();
    t.eq(V().data().Contracts, {}, "entered the town");
    local c = town.getContracts()[0], expected = {};
    ::World.Contracts.showContract(c);
    ::World.Contracts.showContract(c);
    expected[c.getType()] <- [1, V().clock(), 1.0];
    t.eq(V().data().Contracts, expected);
    V().Data = null;
    t.eq(V().data().Contracts, expected);
});

test("days played add up across campaigns", function (t) {
    forget();
    V().data().Clock = 40;
    ::World.Flags.set("vibe_SeenDay", ::World.getTime().Days);
    yield t.days(2, {quiet = true});
    t.eq(V().clock(), 42);
    t.eq(V().clock(), 42);
});

// Ids of the events fired from now on, into the array returned
local function recordFires() {
    local fired = [];
    foreach (e in ::World.Events.m.Events) {
        local fire = e.fire;
        e.fire <- function () {
            fired.push(this.getID());
            return fire();
        }
    }
    return fired;
}

test("an event fired is remembered", function (t) {
    forget();
    // Or they starve and desert, all of them
    for (local i = 0; i < 12; i++) {
        local food = ::new("scripts/items/supplies/ground_grains_item");
        food.m.GoodForDays = 40;
        ::World.Assets.getStash().add(food);
    }
    local fired = recordFires();
    yield t.days(30, {quiet = true, events = true});
    local seen = [];
    foreach (id, s in V().data().Events) seen.push(id);
    local unique = {};
    foreach (id in fired) unique[id] <- true;
    local ids = [];
    foreach (id, _ in unique) ids.push(id);
    t.ok(ids.len() > 0, "some event fired");
    t.eq(sorted(seen), sorted(ids));
});

test("a sighting counts less with time, halved in 100 days, the forgotten weigh up to thrice", function (t) {
    forget();
    local now = V().clock();
    V().data().Events["event.a"] <- [1, now, 1.0];
    V().data().Events["event.b"] <- [1, now - 100, 1.0];
    V().data().Events["event.c"] <- [1, now - 300, 1.0];
    V().data().Events["event.d"] <- [5, now - 100, 4.0];
    local f = @(_id) V().familiarity("Events", _id);
    t.eq([f("event.a"), f("event.b"), f("event.c"), f("event.d"), f("event.unseen")], [1.0, 0.5, 0.125, 2.0, 0.0]);
    t.eq([V().mult(1.0), V().mult(0.5), V().mult(0.125), V().mult(2.0), V().mult(0.0)], [1.0, 2.0, 2.75, 1.0, 3.0]);
    V().see("Events", ["event.b"]);
    t.eq(V().data().Events["event.b"], [2, now, 1.5]);
});

test("the first version's file reads on", function (t) {
    forget();
    ::Vibe.msu.PersistentData.createFile(V().File, {Clock = 7, Contracts = {["contract.x"] = [2, 5]},
        Events = {["event.y"] = [1, 6]}, Actions = {x_action = "contract.x"}});
    V().Data = null;
    t.eq(V().data(), {Clock = 7, Contracts = {["contract.x"] = [2, 5, 1.0]}, Events = {["event.y"] = [1, 6, 1.0]},
        Actions = {x_action = {["contract.x"] = true}}});
});

test("what Hackflow's Fixes remembered is taken over", function (t) {
    forget();
    local all = ::MSU.System.PersistentData;
    local old = {Clock = 7, Contracts = {["contract.x"] = [2, 5, 1.0]}, Events = {}, Actions = {}};
    all.createFile("MSU#mod_fixes#seen", ::MSU.Class.ArrayData([old]));
    t.eq(V().data(), old);
    ::PersistenceManager.deleteStorage("MSU#mod_fixes#seen");
});

// Contract actions of towns, room made in each town for one more contract, as they had at the start
local function contractActions() {
    local actions = [];
    foreach (f in ::World.FactionManager.getFactionsOfType(::Const.FactionType.Settlement)) {
        f.m.Contracts = [];
        f.m.LastContractTime = 0;
        foreach (a in f.m.Deck)
            if (::IO.scriptFilenameByHash(a.ClassNameHash).find("factions/contracts/") != null) actions.push(a);
    }
    return actions;
}

// Scores of _things updated by _update with the same rolls, after _seen() or with nothing seen
local function scores(_things, _seen, _update) {
    local out = {seen = [], unseen = []};
    foreach (pass in ["seen", "unseen"]) {
        forget();
        if (pass == "seen") _seen();
        foreach (i, x in _things) {
            ::Math.seedRandom(1000 + i);
            _update(x);
            out[pass].push(x.m.Score);
        }
    }
    return out;
}

test("an event unseen weighs thrice, below the 500 of urgent ones", function (t) {
    local events = ::World.Events.m.Events.filter(@(_, _e) !_e.isSpecial());
    local s = scores(events, @() V().see("Events", events.map(@(_e) _e.getID())), @(_e) _e.update());
    local expected = s.seen.map(@(_s) _s <= 0 || _s >= 500 ? _s : ::Math.min(499, ::Math.round(_s * 3.0)));
    t.ok(s.seen.filter(@(_, _s) _s > 0).len() > 0, "some event scores");
    t.eq(s.unseen, expected);
});

// Every action as making a contract of its own, all of them seen just now
local function seenActions(_actions) {
    local types = [];
    foreach (a in _actions) {
        V().data().Actions[a.getID()] <- {["contract.of_" + a.getID()] = true};
        types.push("contract.of_" + a.getID());
    }
    V().see("Contracts", types);
}

test("a contract unseen weighs thrice and rolls its odds again", function (t) {
    local actions = contractActions();
    local s = scores(actions, @() seenActions(actions), @(_a) _a.update());
    local scored = @(_l) _l.filter(@(_, _s) _s > 0).len();
    foreach (i, score in s.seen)
        if (score > 0) t.eq(s.unseen[i], ::Math.round(score * 3.0));
    t.ok(scored(s.unseen) > scored(s.seen), "more contracts offered: " + scored(s.unseen) + " vs " + scored(s.seen));
});

test("an action learns its contract for good, seeing that contract makes the action familiar", function (t) {
    forget();
    local action;
    foreach (a in contractActions()) {
        a.update();
        if (a.m.Score > 0) { action = a; break; }
    }
    local before = action.m.Faction.getContracts().len();
    action.execute();
    local contracts = action.m.Faction.getContracts();
    t.eq(contracts.len(), before + 1);
    local type = contracts.top().getType();
    t.eq(V().data().Actions, {[action.getID()] = {[type] = true}});
    V().Data = null;
    t.eq(V().data().Actions, {[action.getID()] = {[type] = true}});
    t.eq(V().actionMult(action.getID()), 3.0);
    V().see("Contracts", [type]);
    t.eq(V().actionMult(action.getID()), 1.0);
});
