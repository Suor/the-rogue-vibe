// mode: campaign seed=bbtest-battle fresh=1
// mods: mod_reforged mod_vibe@dev stdlib@dev
// needs: ui

local results = @() ::Tactical.State.m.TacticalCombatResultScreen;

test("a lucky find glows green among the loot and says who found it", function (t) {
    foreach (bro in t.roster()) bro.getSkills().removeByID("trait.lucky");
    t.roster()[0].getSkills().add(::new("scripts/skills/traits/lucky_trait"));
    ::Settings.getGameplaySettings().AutoLoot = false;
    t.state.rand <- ::Math.rand;
    local battle = t.battle({entities = ::Tales.thugs(1), maxFrames = 6000, player = function (t) {
        if (::Tactical.State.isInLoadingScreen()) return;
        ::Tactical.State.m.__autoplayLeft <- true;
        // Everybody is as lucky as can be from here on
        ::Math.rand = @(_min = 0, _max = 0) _min;
        ::Tales.killAll();
    }});
    yield t.until(@() ::Tales.inBattle() && results().isVisible() && !results().isAnimating(),
        6000, "the results are shown");
    ::Math.rand = t.state.rand;
    ::__lastCombatResult <- ::Tactical.Entities.getCombatResult();
    t.js("Screens.TacticalCombatResultScreen.switchToLootPanel(), true");
    yield t.untilJs("Screens.TacticalCombatResultScreen.mLootPanel.isVisible()"
        + " && $('.loot-panel .vibe-lucky').length > 0");
    local glow = "getComputedStyle($('.loot-panel .vibe-lucky')[0], '::after').backgroundImage"
        + ".indexOf('inventory_slot_lucky.png') > 0";
    t.eq([t.js("$('.loot-panel .vibe-lucky').length"), t.js(glow)], [1, true]);
    if (t.env == "app") t.probe("shot", t.shot("loot"));

    t.hover(".loot-panel .vibe-lucky");
    yield t.untilJs("$('.ui-control-tooltip-module:visible').text().indexOf('Lucky!') >= 0");
    if (t.env == "app") {
        yield t.frames(40);
        t.probe("shot", t.shot("hover"));
    }
    t.unhover(".loot-panel .vibe-lucky");
    results().onLeaveButtonPressed();
    yield battle;
});
