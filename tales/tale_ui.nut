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
    t.eq(t.js("$('.character-screen').hasClass('large') == (window.innerHeight >= 1024)"), true);
    t.probe("size", t.js("[window.innerHeight, $('.skills-module').height()]"));
    t.eq(t.js("$('.stats-module .rf_reach').length"), 0, "reach bar");
    t.eq(t.js("$('.stats-module').text().indexOf('" +
        ::Const.MoraleStateName[bro.getMoraleState()] + "') >= 0"), true, "morale label");
    t.js("Screens.WorldCharacterScreen.mRightPanelModule.mHeaderModule"
        + ".mSwitchToPerksButton.click()");
    yield t.untilJs("$('.perks-module').is(':visible')");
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

test("skills of different items share a row, 8 fit", function (t) {
    ::World.State.showCharacterScreen();
    yield t.untilJs("$('.character-screen .skills-module img').length > 0"
        + " && !$('.character-screen').is(':animated')");
    // The scrollbar takes the 8th icon's place
    t.js("$('.skills-module .skills-row').empty()");
    yield t.frames(60);
    t.js("(function () {"
        + "var m = Screens.WorldCharacterScreen.mCharacterPanelModule.mSkillsModule;"
        + "var row = m.mActiveSkillsRow, skills = [];"
        + "for (var i = 0; i < 4; i++)"
        + " skills.push({id: 's' + i, imagePath: 'ui/traits/trait_icon_19.png'});"
        + "m.addSkillsDIV(row, 0, skills, true); m.addSkillsDIV(row, 0, skills, true)})()");
    yield t.frames(60);
    t.eq(t.js("(function () {"
        + "var tops = $('.skills-module img').map(function () { return $(this).offset().top; });"
        + "return tops.get().filter(function (y) { return y == tops[0]; }).length})()"), 8);
});

test("scrollbar goes away with the bro who needed it", function (t) {
    ::World.State.showCharacterScreen();
    yield t.untilJs("$('.character-screen .skills-module img').length > 0"
        + " && !$('.character-screen').is(':animated')");
    // Fits only when there are 8 in a row
    local fits = t.js("$('.character-screen').hasClass('large')") ? 32 : 8;
    local bars = [];
    foreach (i, count in [fits + 8, fits]) {
        t.js("(function () {"
            + "var source = Screens.WorldCharacterScreen.mDataSource;"
            + "var bros = source.getBrothersList().filter(function (b) { return b; });"
            + "var Id = CharacterScreenIdentifier, bro = bros[" + (1 - i) + "];"
            + "var slots = {}, skills = [];"
            + "for (var i = 0; i < " + count + "; i++)"
            + " skills.push({id: 's' + i, imagePath: 'ui/traits/trait_icon_19.png'});"
            + "for (var slot in Id.ItemSlot) { slots[Id.ItemSlot[slot]] = skills; break; }"
            + "bro[Id.SkillTypes.ActiveSkills] = slots;"
            + "bro[Id.SkillTypes.PassiveSkills] = {};"
            + "bro[Id.SkillTypes.StatusEffects] = {};"
            + "source.selectedBrotherById(bro[Id.Entity.Id])})()");
        yield t.frames(60);
        bars.push(t.js("$('.skills-module .aciSb_bar_v').is(':visible')"));
    }
    t.eq(bars, [true, false]);
});
