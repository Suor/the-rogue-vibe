// mode: campaign seed=bbtest-battle fresh=1
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
//       mod_hackflows_perks@dev mod_bro_studio@dev
// needs: ui
// allow-padding: .random-perk-popup its title and Cancel are centered between frame and cards
// allow-padding: .vibe-favor-popup its title is closer to the frame, as in the game

local perks = "Screens.WorldCharacterScreen.mRightPanelModule.mPerksModule";
local Attributes = ["Hitpoints" "Bravery" "Stamina" "Initiative"
                    "MeleeSkill" "RangedSkill" "MeleeDefense" "RangedDefense"];

local baseOf = function (_bro) {
    local p = _bro.getBaseProperties();
    return Attributes.map(@(a) p[a]);
}

// The first bro with that many level ups and perk points, his screen open
local open = function (_t, _levelUps, _perkPoints, _favor = null) {
    local bro = _t.roster()[0];
    bro.m.LevelUps = _levelUps;
    bro.setPerkPoints(_perkPoints);
    bro.m.Attributes = [];
    bro.fillAttributeLevelUpValues(10);
    foreach (flag in ["Vibe.Favor" "Vibe.Draft" "Vibe.Ups" "RandomPerk.Offer" "RandomPerk.Rejected"])
        bro.getFlags().remove(flag);
    if (_favor != null) bro.getFlags().set("Vibe.Favor", _favor);
    ::World.State.showCharacterScreen();
    return bro;
}
local isOpen = @(t) ::World.State.m.CharacterScreen.isVisible()
    && !::World.State.m.CharacterScreen.isAnimating();
local isClosed = @(t) !::World.State.m.CharacterScreen.isVisible()
    && !::World.State.m.CharacterScreen.isAnimating();
local press = @(_t, _code) _t.js("$(document).trigger($.Event('keyup', {keyCode: "
    + _code + "})), true");
// The game keeps a screen with a popup open, for the next test too
local cancel = @(_t) _t.js("$('.random-perk-popup').findPopupDialogCancelButton().click(), true");

// The inclinations dialog: its button and what is chosen in each row, 0 to 2
local favorButton = @(_t, _name) _t.js("$('.vibe-favor-popup').parent().findPopupDialog"
    + _name + "Button().click(), true");
local picked = @(_t) _t.js("$('.vibe-rocker').get().map(function (r) {"
    + " return '-0+'.indexOf($(r).attr('data-sign')) })");
local pick = @(_t, _i) _t.js("$('.vibe-favor-popup .vibe-rocker .side').eq("
    + _i + ").click(), true");
// Marks on the character screen, by a row's icon
local marks = @(_t) _t.js("$('.stats-module .vibe-favor-mark').get().map(function (m) {"
    + " return [$(m).closest('.stats-row').find('img:first'), $(m)].map(function (img) {"
    + "  return img.attr('src').split('/').pop() }).join(' ') })");

// The attributes and rolls on each card, by icons
local upsOf = @(_t) _t.js("(function () {"
    + "var h = Screens.WorldCharacterScreen.mCharacterPanelModule.mCharacterPanelHeaderModule;"
    + "var l = h.mLevelUpLeftStatsRows, r = h.mLevelUpRightStatsRows;"
    + "var icons = [l.Hitpoints, l.Bravery, l.Fatigue, l.Initiative, r.MeleeSkill, r.RangeSkill,"
    + " r.MeleeDefense, r.RangeDefense].map(function (a) { return a.IconPath });"
    + "return $('.random-perk-card').get().map(function (card) {"
    + " return $(card).find('.vibe-up').get().map(function (up) {"
    + "  return [icons.indexOf($(up).find('img').attr('src')), +$(up).text()] }) }) })()");

test("a level up asks for favors once, then a card gives a perk and 3 attributes", function (t) {
    local bro = open(t, 2, 2);
    yield t.until(isOpen, 300, "the screen is open");
    local rolls = bro.m.Attributes.map(@(a) a[0]);
    t.js("$('.level-container').click(), true");
    yield t.untilJs("$('.vibe-favor-popup .vibe-rocker').length == 8");
    t.eq(t.js(perks + ".isVisible()"), true, "on the perks tab");
    t.eq(picked(t), [1 1 1 1 1 1 1 1], "all are neutral");
    // By rows: Hitpoints for, Bravery for and back, Initiative against,
    // Ranged Skill against, then for
    foreach (i in [2, 8, 7, 9, 15, 17]) pick(t, i);
    t.eq(picked(t), [2 1 1 0 1 2 1 1]);
    t.eq(marks(t), [], "nothing is marked until confirmed");
    favorButton(t, "Ok");
    t.eq(marks(t), ["health.png time_fast.png" "initiative.png neglected.png"
                    "ranged_skill.png time_fast.png"]);
    yield t.untilJs("$('.random-perk-lit').length > 0", 120);
    t.eq(t.js("$('.vibe-favor-popup').length"), 0, "the question is closed");
    yield t.untilJs("$('.random-perk-card').length == 3", 1200);
    t.eq(bro.getFlags().get("Vibe.Favor"), "+00-0+00");

    local ups = upsOf(t);
    foreach (card in ups) {
        local seen = {};
        foreach (up in card) {
            seen[up[0]] <- true;
            t.eq(up[1], rolls[up[0]], "the roll of " + Attributes[up[0]]);
        }
        t.eq(seen.len(), 3, "different attributes");
    }

    local was = baseOf(bro), spent = bro.getPerkPointsSpent();
    foreach (up in ups[1]) was[up[0]] += up[1];
    t.state.spent <- spent;
    press(t, 50);
    yield t.until(@(t) t.roster()[0].getPerkPointsSpent() == t.state.spent + 1, 120, "picked");
    t.eq(baseOf(bro), was, "attributes are up");
    t.eq([bro.m.LevelUps, bro.getPerkPoints(), bro.getFlags().get("Vibe.Ups")], [1, 1, ""]);

    yield t.untilJs("$('.popup-dialog').length == 0");
    press(t, 85);
    yield t.untilJs("$('.random-perk-lit').length > 0", 120);
    t.eq(t.js("$('.vibe-favor-popup').length"), 0, "not asked again");
});

test("U works on the inventory tab, a lone level up gives attributes only", function (t) {
    local bro = open(t, 1, 0, "+000-000");
    yield t.until(isOpen, 300, "the screen is open");
    t.js("Screens.WorldCharacterScreen.mRightPanelModule.mHeaderModule"
        + ".mSwitchToInventoryButton.click()");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3");
    t.eq(t.js(perks + ".isVisible()"), true, "on the perks tab");
    t.eq(t.js("$('.random-perk-card .icon').length"), 0, "no perks");
    local ups = upsOf(t), sets = {};
    foreach (card in ups) {
        local set = "";
        foreach (up in card) set += up[0];
        sets[set] <- true;
    }
    t.eq(sets.len(), 3, "different cards");

    local was = baseOf(bro), had = bro.getPerkPointsSpent();
    foreach (up in ups[0]) was[up[0]] += up[1];
    t.js("$('.random-perk-card:first').click(), true");
    yield t.until(@(t) t.roster()[0].m.LevelUps == 0, 120, "the level up is spent");
    t.eq([baseOf(bro), bro.getPerkPointsSpent()], [was, had]);
    yield t.frames(30);
    t.eq(t.js(perks + ".canRollRandomPerk()"), false, "nothing more to choose");
});

test("a lone perk point gives perks only, the tree gives none", function (t) {
    local bro = open(t, 0, 1);
    yield t.until(isOpen, 300, "the screen is open");
    t.js("Screens.WorldCharacterScreen.mRightPanelModule.mHeaderModule"
        + ".mSwitchToPerksButton.click()");
    t.js(perks + ".getRandomPerkCandidates()[0].Perk.Container.click(), true");
    t.eq(t.js("$('.popup-dialog').length"), 0, "a click on a perk does nothing");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3", 1200);
    t.eq(t.js("[$('.random-perk-card .icon').length, $('.vibe-up').length]"), [3, 0]);
    cancel(t);
});

test("with fewer perks left than cards they repeat, with other attributes", function (t) {
    local bro = open(t, 1, 1, "+000-000");
    yield t.until(isOpen, 300, "the screen is open");
    t.js("(function (p) { p.getRandomPerkCandidates = function () {"
        + " return CharacterScreenPerksModule.prototype.getRandomPerkCandidates.call(this)"
        + ".slice(0, 1) } })(" + perks + ")");
    local names = @(t) t.js("$('.random-perk-card .name').get().map(function (n) {"
        + " return $(n).text() })");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length > 0", 1200);
    local shown = names(t), ups = upsOf(t), sets = {};
    t.eq(shown, [shown[0], shown[0], shown[0]]);
    foreach (card in ups) sets[::std.Debug.pp(card)] <- true;
    t.eq(sets.len(), 3, "different attributes");
    cancel(t);
    yield t.untilJs("$('.popup-dialog').length == 0");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length > 0", 10);
    t.eq([names(t), upsOf(t)], [shown, ups], "the same when reopened");

    local was = baseOf(bro), spent = bro.getPerkPointsSpent();
    foreach (up in ups[2]) was[up[0]] += up[1];
    t.state.spent <- spent;
    press(t, 51);
    yield t.until(@(t) t.roster()[0].getPerkPointsSpent() == t.state.spent + 1, 120, "picked");
    t.eq([baseOf(bro), bro.m.LevelUps, bro.getPerkPoints()], [was, 0, 0]);
    t.js("delete " + perks + ".getRandomPerkCandidates");
});

test("as many attributes as the game gives a level, Bro Studio changes it", function (t) {
    local setting = ::MSU.System.ModSettings.getPanel("mod_bro_studio").getSetting("attrsUps");
    local counts = @(t) upsOf(t).map(@(card) card.len());
    // With all the attributes the cards would be the same
    foreach (pair in [[5, [5, 5, 5]], [8, [8]], [1, [1, 1, 1]]]) {
        setting.set(pair[0]);
        if (pair[0] == 5) open(t, 1, 0, "+000-000");
        else ::World.State.showCharacterScreen();
        yield t.until(isOpen, 300, "the screen is open");
        press(t, 85);
        yield t.untilJs("$('.random-perk-card').length == " + pair[1].len());
        t.eq(counts(t), pair[1], "" + pair[0]);
        cancel(t);
        yield t.untilJs("$('.popup-dialog').length == 0");
        ::World.State.m.CharacterScreen.hide();
        yield t.until(isClosed, 300, "the screen is closed");
    }
    setting.set(3);
});

test("what the level has changed is shown in a row under the cards", function (t) {
    local bro = t.roster()[0];
    bro.addLevelUpChanges("Got lucky", [::new("scripts/skills/traits/lucky_trait")]);
    bro.addLevelUpChanges("Got tough", [::new("scripts/skills/traits/tough_trait")]);
    open(t, 1, 0, "+000-000");
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3");
    t.eq(t.js("[$('.vibe-changes .change-title').text(), $('.vibe-changes img').length]"),
        ["Got luckyGot tough", 2]);
    local top = "$('.vibe-changes .change-title').eq(";
    t.eq(t.js(top + "0).offset().top - " + top + "1).offset().top"), 0);
    cancel(t);
});

// Minimums are 2 2 2 3 1 2 1 2
foreach (c in [
    {Name = "a roll over its minimum"
     Rolls = [4 4 2 4 1 5 2 4], Weights = [162 3 9 18 9 36 18 27]}
    {Name = "a veteran's one over 1"
     Rolls = [2 2 1 2 1 1 2 1], Weights = [108 2 9 18 9 9 18 9]}
]) {
local rolls = c.Rolls, weights = c.Weights;
test("weights: favored x6, neglected x1/9, " + c.Name, function (t) {
    local bro = open(t, 1, 0, "+-000000");
    ::World.State.m.CharacterScreen.hide();
    yield t.until(isClosed, 300, "the screen is closed");
    foreach (i, roll in rolls) bro.m.Attributes[i][0] = roll;
    ::World.State.showCharacterScreen();
    yield t.until(isOpen, 300, "the screen is open");
    t.js("(function () { var sample = RandomPerk.sample; RandomPerk.sample = function (p, n, w) {"
        + " window.vibeWeights = w; RandomPerk.sample = sample; return sample(p, n, w) } })()");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3");
    t.eq(t.js("vibeWeights.map(function (w) { return Math.round(w * 9) })"), weights);
    cancel(t);
});
}

test("perks of favored attributes come more often, of neglected ones rarer", function (t) {
    // Skilled in melee, so ranged perks are rarer already
    local bro = open(t, 1, 1, "00000000"), p = bro.getBaseProperties();
    yield t.until(isOpen, 300, "the screen is open");
    t.eq(p.MeleeSkill - p.RangedSkill >= 10, true);
    // Times its weight without inclinations
    local times = @(_favor, _id, _group) t.js("(function (p) {"
        + "var b = p.mDataSource.getSelectedBrother(), style = b.random_perk.Style;"
        + "var perk = {ID: 'perk." + _id + "', PerkGroupIDs: ['pg." + _group + "']};"
        + "var res = ['" + _favor + "', '00000000'].map(function (favor) {"
        + " b.vibe.Favor = favor; b.random_perk.Style = style; return p.getRandomPerkWeight(perk)});"
        + "b.random_perk.Style = style; return res[0] / res[1] })(" + perks + ")");
    foreach (c in [
        // HP, Resolve, Fatigue, Initiative, Melee and Ranged Skill, Melee and Ranged Defense
        ["+0000000", "colossus", "rf_tough", 2],
        ["-0000000", "colossus", "rf_tough", 0.5],
        ["-0000000", "killing_frenzy", "rf_tough", 1],
        ["+0+00000", "rf_fruits_of_labor", "rf_laborer", 2],
        ["+0-00000", "rf_fruits_of_labor", "rf_laborer", 1],
        ["000+0000", "overwhelm", "rf_ranged", 2],
        // Light armor wants initiative, the heavy one wants fatigue and does without HP
        ["000+0000", "nimble", "rf_light_armor", 2],
        ["-0+00000", "nimble", "rf_light_armor", 0.5],
        ["-0+00000", "battle_forged", "rf_heavy_armor", 2],
        // Good for anyone, no need to come more often
        ["000000++", "rf_survival_instinct", "rf_vigorous", 1],
        ["0000+-00", "rf_deep_impact", "rf_hammer", 2],
        ["0000+-00", "rf_swordmaster_reaper", "rf_swordmaster", 2],
        ["0000+-00", "rf_iron_sights", "rf_crossbow", 0.5],
        // Not only it's favored, the other side isn't his anymore
        ["0000-+00", "rf_iron_sights", "rf_crossbow", 4],
        ["0000-+00", "rf_deep_impact", "rf_hammer", 0.25],
        ["0000++00", "rf_iron_sights", "rf_crossbow", 4],
    ]) t.eq(times(c[0], c[1], c[2]), c[3], c[0] + " " + c[1]);
    t.eq(t.js("(function (p) { var b = p.mDataSource.getSelectedBrother();"
        + "return ['', '+0000000', ''].map(function (favor) { b.vibe.Favor = favor;"
        + " return p.getRandomPerkWeight({ID: 'perk.colossus', PerkGroupIDs: []}) })"
        + ".map(function (w, i, all) { return w / all[0] }) })(" + perks + ")"),
        [1, 2, 1], "nothing is left for a bro with no inclinations yet");
    ::World.State.m.CharacterScreen.hide();
});

test("inclinations chosen are there after a cancel and a reload", function (t) {
    open(t, 1, 0);
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    foreach (i in [2, 9]) pick(t, i);
    favorButton(t, "Cancel");
    yield t.untilJs("$('.popup-dialog').length == 0");
    press(t, 85);
    t.eq(picked(t), [2 1 1 0 1 1 1 1], "after a cancel");
    pick(t, 23);
    favorButton(t, "Cancel");
    ::World.State.m.CharacterScreen.hide();
    t.save("draft");
    yield t.load("draft");
    ::World.State.showCharacterScreen();
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    t.eq(picked(t), [2 1 1 0 1 1 1 2], "after a reload");
    favorButton(t, "Ok");
    yield t.untilJs("$('.random-perk-card').length == 3");
    t.eq(t.roster()[0].getFlags().get("Vibe.Favor"), "+00-000+");
    cancel(t);
});

test("only an icon and a meter show a tooltip in inclinations, not buttons", function (t) {
    open(t, 1, 0);
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.vibe-rocker').length == 8");
    // Moves the mouse as the page sees it, to a point of a row's part, keeps tooltips asked for
    t.js(@"(function () {
        var over = null, tm = Screens.TooltipScreen.mTooltipModule;
        var query = tm.notifyBackendQueryTooltipData;
        tm.notifyBackendQueryTooltipData = function (_data) {
            vibeAsked.push(_data.elementId);
            return query.apply(this, arguments);
        };
        window.vibeMove = function (row, part, x, y) {
            var box = $('.vibe-favor-popup .row').eq(row).find(part)[0].getBoundingClientRect();
            x = box.left + box.width * x;
            y = box.top + box.height * y;
            var to = document.elementFromPoint(x, y);
            // The original's page has no MouseEvent constructor
            var send = function (el, type, related) {
                var e = document.createEvent('MouseEvents');
                e.initMouseEvent(type, true, true, window, 0, x, y, x, y,
                                 false, false, false, false, 0, related);
                el.dispatchEvent(e);
            };
            if (over) send(over, 'mouseout', to);
            send(to, 'mouseover', over);
            over = to;
            window.vibeAsked = [];
        };
    })(), true");
    local id = @(t, _side, _row) t.js("(function (rows) {"
        + " return rows[Object.keys(rows)[" + _row + "]].TooltipId })(Screens.WorldCharacterScreen"
        + ".mCharacterPanelModule.mCharacterPanelHeaderModule.mLevelUp" + _side + "StatsRows)");
    foreach (c in [
        [1, "> img:first", 0.5, 0.5, [id(t, "Left", 1)]],
        [2, ".vibe-rocker .side:first", 0.5, 0.5, []],
        [1, ".l-progressbar-container", 0.5, 0.5, [id(t, "Left", 1)]],
        [6, ".vibe-rocker .side:last", 0.5, 0.5, []],
        // Under the stars
        [1, ".l-progressbar-container", 0.1, 0.1, [id(t, "Left", 1)]],
    ]) {
        t.js("vibeMove(" + c[0] + ", '" + c[1] + "', " + c[2] + ", " + c[3] + "), true");
        if (c[4].len() > 0) yield t.untilJs("vibeAsked.length > 0");
        else yield t.frames(40);
        t.eq(t.js("vibeAsked"), c[4], "row " + c[0] + " " + c[1]);
    }
    favorButton(t, "Cancel");
});

test("a rocker gives to where a push moves it, a second push levels it", function (t) {
    open(t, 1, 0);
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.vibe-rocker').length == 8");
    // A side by index and what is done to it, then the tilt
    foreach (c in [
        [0 "mouseenter" "left_half"], [0 "mouseleave" "level"], [1 "mouseenter" "level"],
        [2 "mouseenter" "right_half"], [2 "click" "right"], [1 "mouseenter" "right_half"],
        [1 "mouseleave" "right"], [2 "mouseenter" "right"], [2 "click" "level"],
        [0 "click" "left"], [2 "mouseenter" "right_half"], [1 "click" "level"],
    ]) {
        t.js("$('.vibe-rocker:first .side').eq(" + c[0] + ").trigger('" + c[1] + "'), true");
        t.eq(t.js("$('.vibe-rocker:first').attr('data-tilt')"), c[2], c[0] + " " + c[1]);
    }
    favorButton(t, "Cancel");
});

test("a rocker clacks when pushed, softer when levelled, not under the mouse", function (t) {
    open(t, 1, 0);
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.vibe-rocker').length == 8");
    t.state.sound <- ::Sound;
    ::getroottable().Sound = {
        Played = []
        function play(_file, _volume) { Played.push(_file); }
    };
    t.js("$('.vibe-rocker:first .side:first').trigger('mouseenter'), true");
    // The second push in the middle moves nothing
    foreach (i in [0 2 1 1 3]) pick(t, i);
    yield t.until(@(t) ::Sound.Played.len() >= 4, 120, "played");
    local played = ::Sound.Played;
    ::getroottable().Sound = t.state.sound;
    t.eq(played, ["sounds/vibe/rocker_push.wav" "sounds/vibe/rocker_push.wav"
                  "sounds/vibe/rocker_level.wav" "sounds/vibe/rocker_push.wav"]);
    favorButton(t, "Cancel");
});

test("attributes go first on the character screen, as in inclinations", function (t) {
    open(t, 1, 0, "00000000");
    yield t.until(isOpen, 300, "the screen is open");
    t.eq(t.js("$('.stats-module .stats-column').get().map(function (column) {"
        + " return $(column).find('.stats-row').get().map(function (row) {"
        + "  return $(row).find('img:first').attr('src').split('/').pop() }) })"),
        [["health.png", "bravery.png", "fatigue.png", "initiative.png",
          "armor_head.png", "armor_body.png", "action_points.png", "morale.png"],
         ["melee_skill.png", "ranged_skill.png", "melee_defense.png", "ranged_defense.png",
          "regular_damage.png", "armor_damage.png", "chance_to_hit_head.png", "vision.png"]]);
    ::World.State.m.CharacterScreen.hide();
});

test("inclinations cover neither perks nor attributes", function (t) {
    open(t, 1, 1);
    yield t.until(isOpen, 300, "the screen is open");
    t.js("$('.level-container').click(), true");
    yield t.untilJs("$('.vibe-favor-popup .vibe-rocker').length == 8");
    t.eq(t.js("(function (d) { return ['.perks-module .l-perk-container',"
        + " '.stats-module .stats-row'].map(function (what) { return $(what).filter(function () {"
        + "  var b = this.getBoundingClientRect();"
        + "  return b.left < d.right && b.right > d.left && b.top < d.bottom && b.bottom > d.top"
        + " }).length }).concat($('.perks-module .l-perk-container').length > 0,"
        + " $('.stats-module .stats-row').length, d.bottom <= window.innerHeight)"
        + " })($('.vibe-favor-popup')[0].getBoundingClientRect())"), [0, 0, true, 16, true]);
    favorButton(t, "Cancel");
    ::World.State.m.CharacterScreen.hide();
});

test("inclinations are marked for the bro shown only", function (t) {
    open(t, 1, 0, "-000000+");
    yield t.until(isOpen, 300, "the screen is open");
    local his = ["health.png neglected.png" "ranged_defense.png time_fast.png"];
    t.eq(marks(t), his);
    local select = @(t, _i) t.js("(function (s) { s.selectedBrotherById("
        + t.roster()[_i].getID() + ") })(Screens.WorldCharacterScreen.mDataSource), true");
    select(t, 1);
    t.eq(marks(t), []);
    select(t, 0);
    t.eq(marks(t), his);
    ::World.State.m.CharacterScreen.hide();
});

test("the cards survive a reload", function (t) {
    open(t, 1, 1, "+000-000");
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3", 1200);
    local cards = @(t) t.js("$('.random-perk-card').map(function () {"
        + " return $(this).text() }).get()");
    local was = cards(t), ups = upsOf(t);
    cancel(t);
    ::World.State.m.CharacterScreen.hide();
    t.save("dealt");
    yield t.load("dealt");
    ::World.State.showCharacterScreen();
    yield t.until(isOpen, 300, "the screen is open");
    press(t, 85);
    yield t.untilJs("$('.random-perk-card').length == 3", 10);
    t.eq([cards(t), upsOf(t)], [was, ups]);
    cancel(t);
});

test("with no rogue level ups it's the usual dialog, perks are picked or rolled", function (t) {
    ::Vibe.setModes(true, false);
    local bro = open(t, 1, 2);
    yield t.until(isOpen, 300, "the screen is open");
    t.js("$('.level-container').click(), true");
    yield t.untilJs("$('.levelup-popup').length == 1");
    t.eq(t.js("$('.vibe-favor-popup').length"), 0, "no inclinations");
    t.js("$('.levelup-popup').findPopupDialogCancelButton().click(), true");
    yield t.untilJs("$('.popup-dialog').length == 0");

    t.js("Screens.WorldCharacterScreen.mRightPanelModule.mHeaderModule"
        + ".mSwitchToPerksButton.click(), true");
    press(t, 85);
    yield t.frames(30);
    t.eq(t.js("$('.popup-dialog').length"), 0, "no key for cards");
    t.eq(t.js("(function (p) { var row = p.mPerkTree[0];"
        + " return row.filter(function (k) { return !k.Unlocked && !p.isPerkUnlockable(k); })"
        + ".length })(" + perks + ")"), 0, "the first row is free to pick");

    t.js(perks + ".rollRandomPerk(), true");
    yield t.untilJs("$('.random-perk-card').length > 0", 1200);
    t.eq(t.js("$('.random-perk-card').length"),
        ::RandomPerk.Mod.ModSettings.getSetting("choices").getValue(), "as Random Perk is set");
    t.eq(t.js("$('.vibe-up').length"), 0, "no attributes");
    cancel(t);
    t.eq([bro.m.LevelUps, bro.getPerkPoints()], [1, 2], "nothing is spent");
});
