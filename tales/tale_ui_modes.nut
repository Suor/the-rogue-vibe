// mode: menu
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev mod_bro_studio@dev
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

test("a new campaign goes on only with an oath to not micro or without auto-battle", function (t) {
    ::RootState.get("MainMenuState").m.MainMenuScreen.getMainMenuModule()
        .onNewCampaignButtonPressed();
    yield t.until(@() module().isVisible(), 600, "the New Campaign screen");
    foreach (_ in [1 2]) press(t, "footerStartAction");
    yield t.frames(30);
    t.eq(state(t), [true, true, true, false, "visible", true], "not sworn");
    t.eq(t.js(menu + ".mStartButton.text()"), "Next");
    check(t, "Oath", true);
    t.eq(state(t), [true, true, true, true, "visible", false], "sworn");
    check(t, "Oath", false);
    check(t, "AutoBattle", false);
    t.eq(state(t), [true, false, true, false, "hidden", false], "nothing to swear");
    t.eq(t.js(menu + ".collectSettings().vibe"), {AutoBattle = false, RogueLevelUp = true});

    press(t, "footerStartAction");
    t.eq(t.js(menu + ".mDifficultySelectionPanel.is(':visible')"), true, "on to difficulty");
    t.eq(t.js(menu + ".mStartButton.text()"), "Start");
    press(t, "footerCancelAction");
    check(t, "AutoBattle", true);
    t.eq(state(t), [true, true, true, false, "visible", true], "and back");
    press(t, "footerCancelAction");
    t.eq(t.js(menu + ".mCompanyCrisisSelectionPanel.is(':visible')"), true, "back to company");
    t.eq(t.js(menu + ".mStartButton.attr('disabled') == 'disabled'"), false);
    press(t, "footerStartAction");
    t.eq(state(t), [true, true, true, false, "visible", true], "and forth");
});

test("mods' settings come after it, with veteran levels as chosen", function (t) {
    local levels = @() ["perksVeteran" "attrsVeteran"].map(function (id) {
        local setting = ::BroStudio.Mod.ModSettings.getSetting(id);
        return [setting.getValue(), setting.isLocked()];
    });
    foreach (mode in [[false, true, 12], [true, false, 14]]) {
        check(t, "AutoBattle", mode[0]);
        check(t, "RogueLevelUp", mode[1]);
        check(t, "Oath", true);
        foreach (_ in [1 2]) press(t, "footerStartAction");
        yield t.until(@() ::MSU.SettingsScreen.isVisible() && !::MSU.SettingsScreen.isAnimating(),
            600, "mods' settings");
        t.eq(levels(), [[mode[2], true], [mode[2], true]]);
        ::MSU.SettingsScreen.onCancelButtonPressed();
        yield t.until(@() module().isVisible() && !module().isAnimating(), 600, "New Campaign");
        press(t, "footerCancelAction");
    }
});
