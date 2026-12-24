// mode: campaign seed=bbtest-battle
// mods: mod_reforged mod_vibe@dev stdlib@dev
// needs: ui

test("character screen: room for traits, morale instead of reach", function (t) {
    local bro = t.roster()[0];
    foreach (trait in ["huge", "brave", "tough", "strong", "iron_lungs", "quick", "loyal",
                       "optimist", "determined", "swift", "eagle_eyes", "fearless"])
        bro.getSkills().add(::new("scripts/skills/traits/" + trait + "_trait"));
    ::World.State.showCharacterScreen();
    yield t.untilJs("$('.character-screen .skills-module img').length > 12"
        + " && !$('.character-screen').is(':animated')");
    yield t.frames(60);
    t.shot("character");
    t.eq(t.js("$('.character-screen').hasClass('large') == (window.innerHeight >= 1024)"), true);
    t.probe("size", t.js("[window.innerHeight, $('.skills-module').height()]"));
    t.eq(t.js("$('.stats-module .rf_reach').length"), 0, "reach bar");
    t.eq(t.js("$('.stats-module').text().indexOf('" +
        ::Const.MoraleStateName[bro.getMoraleState()] + "') >= 0"), true, "morale label");
    t.js("Screens.WorldCharacterScreen.mRightPanelModule.mHeaderModule"
        + ".mSwitchToPerksButton.click()");
    yield t.untilJs("$('.perks-module').is(':visible')");
    yield t.frames(60);
    t.shot("perks");
});

test("tooltips drop reach lines", function (t) {
    local link = ::Reforged.Mod.Tooltips.parseString("+1 [reach|Concept.Reach]");
    t.eq(t.js("(function () {"
        + "var m = Screens.TooltipScreen.mTooltipModule;"
        + "m.buildFromData([{id: 1, type: 'title', text: 'Sword'},"
        + "{id: 5, type: 'text', icon: 'ui/icons/rf_reach.png', text: 'Has a reach of 4'},"
        + "{id: 7, type: 'text', icon: 'ui/icons/special.png', text: '" + link + "'},"
        + "{id: 6, type: 'text', icon: 'ui/icons/special.png', text: 'Kept'}], false, 'ui-item');"
        + "var s = m.mContainer.text(); m.mContainer.empty();"
        + "return [s.indexOf('reach') >= 0, s.indexOf('Kept') >= 0]})()"), [false, true]);
});
