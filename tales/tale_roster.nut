// mode: campaign seed=bbtest-battle
// matrix: reforged, hardened
// mods: mod_vibe@dev stdlib@dev
//       reforged: mod_reforged
//       hardened: mod_hardened

local hardened = ::Hooks.hasMod("mod_hardened");

local limits = function (_max, _inCombat) {
    local a = ::World.Assets, old = [a.m.BrothersMax, a.m.BrothersMaxInCombat];
    a.m.BrothersMax = _max;
    a.m.BrothersMaxInCombat = _inCombat;
    local ret = [a.getBrothersMax(), a.getBrothersMaxInCombat()];
    a.m.BrothersMax = old[0];
    a.m.BrothersMaxInCombat = old[1];
    return ret;
}

test("4 more brothers in the company and in battle, as many as there are places", function (t) {
    if (hardened) t.skip("has its own limits");
    t.eq(limits(20, 12), [24, 16], "most origins");
    t.eq(limits(12, 12), [16, 16], "Lone Wolf, Gladiators");
    t.eq(limits(25, 16), [27, 18], "Militia, Manhunters");
    t.eq(limits(27, 18), [27, 18], "all places taken");
    t.eq(limits(25, 10), [23, 14], "9 in reserve at most");
});

test("a full company has a place for everyone and fights in full", function (t) {
    local a = ::World.Assets, roster = ::World.getPlayerRoster();
    for (local i = a.getBrothersMax() - roster.getSize(); i > 0; i--)
        roster.create("scripts/entity/tactical/player").setStartValuesEx(["farmhand_background"]);
    a.updateFormation(true);
    local places = roster.getAll().map(@(b) b.getPlaceInFormation());
    t.eq(places.filter(@(_, p) p > 26), [], "without a place");
    local inFront = places.filter(@(_, p) p < 18).len();
    t.eq(inFront, a.getBrothersMaxInCombat(), "in front");

    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        t.state.fought <- ::Tactical.Entities.getInstancesOfFaction(::Const.Faction.Player).len();
    }], @() ::Tactical.Entities.getInstancesOfFaction(::Const.Faction.Player)[0])});
    t.eq(t.state.fought, inFront, "in battle");
});
