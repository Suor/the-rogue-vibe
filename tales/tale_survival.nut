// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_reforged stdlib@dev
// needs: map
// include: lib/survival.nut

survivalTests();

test("a sapling is spent on a bro who resists its roots", function (t) {
    ::Tales.toughen();
    t.roster()[0].getSkills().add(::new("scripts/skills/perks/perk_hold_out"));
    yield t.battle({entities = ::Tales.thugs(2), player = ::Tales.scripted([function (t) {
        local thug = ::Tales.hostiles()[0], bro = t.roster()[0];
        t.state.got <- [::getsHeld(thug, bro, "rf_schrat_small_root_skill", "effects.rooted", 33),
                        thug.isAlive()];
    }], @() null)});
    t.eq(t.state.got, [[false, false], false]);
});

test("texts add a line to Reforged's effects", function (t) {
    local last = function (_id) {
        local text = ::Const.Perks.findById(_id).Tooltip;
        t.eq(::new("scripts/skills/perks/" + ::std.Str.replace(_id, ".", "_")).m.Description, text);
        local lines = split(text, "\n");
        t.probe(_id, text);
        return [lines.filter(@(_, l) l.find("• ") == 0).len(), lines.top()];
    }
    local parse = @(s) ::Reforged.Mod.Tooltips.parseString(s);
    t.eq(last("perk.hold_out"), [4, "• " + parse("Have a [color=" + ::Const.UI.Color.PositiveValue
        + "]33%[/color] chance to resist a negative [status effect|Concept.StatusEffect] "
        + "altogether, including [$ $|Skill+net_effect], [$ $|Skill+web_effect] and "
        + "[$ $|Skill+rooted_effect].")]);
    t.eq(last("perk.nine_lives"), [3, "• " + parse("When struck down, the chance to survive with a "
        + "[permanent injury|Concept.InjuryPermanent] is at least [color="
        + ::Const.UI.Color.PositiveValue + "]61%[/color], unless killed by a fatality.")]);
});
