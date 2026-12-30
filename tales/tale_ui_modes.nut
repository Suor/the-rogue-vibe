// mode: menu
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
// needs: ui

local module = @() ::RootState.get("MainMenuState").m.MainMenuScreen.getNewCampaignMenuModule();
local menu = "Screens.MainMenuScreen.mNewCampaignModule";
local state = @(_t) _t.js("(function (m) { return [m.mVibePanel.is(':visible'),"
    + " m.mVibeAutoBattle.is(':checked'), m.mVibeRogueLevelUp.is(':checked'),"
    + " m.mVibeOath.is(':checked'), m.mVibeOath.parent().css('visibility'),"
    + " m.mStartButton.attr('disabled') == 'disabled'] })(" + menu + ")");
local press = @(_t, _name) _t.js(menu + "." + _name + "(), true");
local check = @(_t, _name, _on) _t.js(menu + ".mVibe" + _name + ".iCheck('"
    + (_on ? "check" : "uncheck") + "'), true");

test("a new campaign starts only with an oath to not micro or without auto-battle", function (t) {
    ::RootState.get("MainMenuState").m.MainMenuScreen.getMainMenuModule()
        .onNewCampaignButtonPressed();
    yield t.until(@() module().isVisible(), 600, "the New Campaign screen");
    foreach (_ in [1 2 3]) press(t, "footerStartAction");
    yield t.frames(30);
    t.eq(state(t), [true, true, true, false, "visible", true], "not sworn");
    t.eq(t.js(menu + ".mStartButton.text()"), "Start");
    check(t, "Oath", true);
    t.eq(state(t), [true, true, true, true, "visible", false], "sworn");
    check(t, "Oath", false);
    check(t, "AutoBattle", false);
    t.eq(state(t), [true, false, true, false, "hidden", false], "nothing to swear");
    t.eq(t.js(menu + ".collectSettings().vibe"), {AutoBattle = false, RogueLevelUp = true});

    press(t, "footerCancelAction");
    t.eq(t.js(menu + ".mDifficultySelectionPanel.is(':visible')"), true, "back to difficulty");
    t.eq(t.js(menu + ".mStartButton.text()"), "Next");
    check(t, "AutoBattle", true);
    t.eq(t.js(menu + ".mStartButton.attr('disabled') == 'disabled'"), true);
    press(t, "footerStartAction");
    t.eq(state(t), [true, true, true, false, "visible", true], "and forth");
});
