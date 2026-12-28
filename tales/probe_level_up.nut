// mode: campaign seed=bbtest-battle fresh=1
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev mod_hackflows_perks@dev
// needs: ui
// langs: en ru

// Shots of the level up in all its states, for --env app
local isOpen = @(t) ::World.State.m.CharacterScreen.isVisible()
    && !::World.State.m.CharacterScreen.isAnimating();
local press = @(_t, _code) _t.js("$(document).trigger($.Event('keyup', {keyCode: "
    + _code + "})), true");

foreach (name in ["cards3", "ups3", "ups6", "cards6", "perks", "cards1", "veteran", "changes",
                "five", "eight", "ups8", "cards8", "repeat"]) {
    local state = name;
    test(state, function (t) {
        local lang = "Rosetta" in getroottable() ? "ru" : "en";
        local bro = t.roster()[0], skills = bro.getSkills();
        foreach (id in ["bright" "dumb" "determined" "mad"]) skills.removeByID("trait." + id);
        if (state == "ups6" || state == "cards6") {
            foreach (s in ["traits/bright_trait" "perks/perk_student" "traits/mad_trait"])
                skills.add(::new("scripts/skills/" + s));
            while (::UIDataHelper.convertEntityToUIData(bro, null).vibe.Choices < 6)
                bro.m.LevelUpsSpent++;
        }
        if (state == "cards8") {
            foreach (s in ["traits/bright_trait" "perks/perk_student" "traits/mad_trait"
                           "traits/irrational_trait" "backgrounds/apprentice_background"])
                skills.add(::new("scripts/skills/" + s));
            while (::UIDataHelper.convertEntityToUIData(bro, null).vibe.Choices < 8)
                bro.m.LevelUpsSpent++;
        }
        if (state == "cards1")
            foreach (s in ["traits/dumb_trait" "injury_permanent/brain_damage_injury"])
                skills.add(::new("scripts/skills/" + s));
        bro.m.LevelUps = state == "perks" ? 0 : 1;
        bro.setPerkPoints(state == "ups3" || state == "ups6" || state == "ups8"
            || state == "veteran" ? 0 : 1);
        bro.m.Attributes = [];
        bro.fillAttributeLevelUpValues(10, false, state == "veteran");
        local asks = state == "cards3" || state == "changes";
        if (!asks) bro.getFlags().set("Vibe.Favor", "+000-000");
        if (state == "changes")
            bro.addLevelUpChanges("Test title", [skills.getSkillByID("trait.lucky")
                || ::new("scripts/skills/traits/lucky_trait")]);

        ::World.State.showCharacterScreen();
        yield t.until(isOpen, 300, "the screen is open");
        t.js("Constants.Game.MAX_STATS_INCREASE_COUNT = "
            + (state == "five" ? 5 : state == "eight" || state == "ups8" ? 8 : 3));
        if (state == "repeat")
            t.js("(function (p) { p.getRandomPerkCandidates = function () {"
                + " return CharacterScreenPerksModule.prototype.getRandomPerkCandidates.call(this)"
                + ".slice(0, 2) } })(Screens.WorldCharacterScreen.mRightPanelModule.mPerksModule)");
        if (asks) {
            t.js("$('.level-container').click(), true");
            yield t.untilJs("$('.vibe-favor-popup').length > 0");
            foreach (i in [0, 5, 10])
                t.js("$('.vibe-favor-popup .vibe-favor-button .ui-control').eq(" + i
                    + ").click(), true");
            yield t.frames(20);
            t.shot(lang + "_favor_" + state);
            t.js("$('.vibe-favor-popup').parent().findPopupDialogOkButton().click(), true");
        } else press(t, 85);
        yield t.untilJs("$('.random-perk-card:last').css('opacity') == 1", 1800);
        yield t.frames(5);
        t.shot(lang + "_" + state);
    });
}
