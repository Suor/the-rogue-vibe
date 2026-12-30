// mode: campaign seed=bbtest-battle
// mods: mod_vibe_vanilla stdlib@dev mod_modern_hooks
// needs: map
// include: lib/survival.nut

survivalTests();

test("texts add a paragraph to vanilla ones", function (t) {
    local last = function (_id) {
        t.probe(_id, ::Const.Perks.LookupMap[_id].Tooltip);
        return split(::Const.Perks.LookupMap[_id].Tooltip, "\n");
    }
    local good = @(s) "[color=" + ::Const.UI.Color.PositiveValue + "]" + s + "[/color]";
    local hold = last("perk.hold_out"), nine = last("perk.nine_lives");
    t.eq([hold.len(), hold.top()], [2, "Gives a " + good("33%") + " chance to resist a negative "
        + "status effect altogether, including being netted, webbed or rooted."]);
    t.eq([nine.len(), nine.top()], [2, "When struck down, the chance to survive with a permanent "
        + "injury is at least " + good("61%") + ", unless killed by a fatality."]);
});
