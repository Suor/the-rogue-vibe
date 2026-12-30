// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
// langs: ru

local hasLatin = @(_text) regexp("[A-Za-z]{2,}").search(_text) != null;
local strip = function (_text) {
    foreach (tag in [regexp("\\[[^\\]]*\\]"), regexp("<[^>]*>")]) {
        local found;
        while ((found = tag.search(_text)) != null)
            _text = _text.slice(0, found.begin) + _text.slice(found.end);
    }
    return _text;
}

test("ru: perk texts Vibe rewrites have no English", function (t) {
    foreach (id in ["mastery.axe" "rf_bolster" "rf_ghostlike" "rf_phalanx" "shield_expert"]) {
        local text = strip(::Const.Perks.findById("perk." + id).Tooltip);
        t.eq([id, hasLatin(text), text.len() > 100], [id, false, true], text);
    }
});

test("ru: the lucky trait", function (t) {
    local tooltip = ::Rosetta.translateTooltip(::new("scripts/skills/traits/lucky_trait")
        .getTooltip());
    t.eq(tooltip.top().text, "Шансы получше то тут, то там");
});

test("ru: a shield in the company colors", function (t) {
    local shield = ::new("scripts/items/shields/kite_shield");
    shield.onPaintInCompanyColors();
    local tooltip = ::Rosetta.translateTooltip(shield.getTooltip());
    local line = tooltip.filter(@(_, e) "icon" in e && e.icon == "ui/icons/bravery.png")[0];
    t.eq(strip(line.text), "+5 к решимости за цвета отряда");
});

test("ru: a hit on a shield in the combat log", function (t) {
    local who = "[color=#1e468f]Саид[/color]", whose = "[color=#8f1e1e]Разбойник[/color]";
    t.eq([
        who + " has hit " + whose + "'s shield for 4 damage"
        who + " has destroyed " + whose + "'s shield"
    ].map(@(s) strip(::Rosetta._(s))), [
        "Саид нанёс щиту Разбойник 4 урона"
        "Саид уничтожает щит Разбойник"
    ]);
});

test("ru: Reach Advantage counts blows on shields", function (t) {
    local text = strip(::Const.Perks.LookupMap["perk.reach_advantage"].Tooltip);
    local line = "• Удар, принятый на щит, считается попаданием.";
    t.eq(text.slice(-line.len()), line);
});

test("ru: polearm adjacency doesn't mention reach", function (t) {
    local bro = t.roster()[0];
    ::Tales.equip(bro, "scripts/items/weapons/billhook");
    local skill = bro.getSkills().getSkillByID("special.rf_polearm_adjacency");
    local texts = skill.getTooltip().filter(@(_, e) e.id == 10).map(@(e) strip(e.text));
    t.eq(texts, ["-10% шанс попасть по рядом стоящему противнику"]);
});

test("ru: luck in the combat log and the loot", function (t) {
    local name = "[color=#1e468f]Саид[/color]";
    t.eq([
        "Lucky! " + name + " cheats death"
        "Lucky! " + name + " gets extra loot"
        "Lucky! Саид found this"
    ].map(::Rosetta._), [
        "Повезло! " + name + " обманул смерть"
        "Повезло! " + name + " добыл больше трофеев"
        "Повезло! Нашёл Саид"
    ]);
});

test("ru: the level up, its key and the locked setting of Random Perk", function (t) {
    local texts = ::UIDataHelper.convertEntityToUIData(t.roster()[0], null).vibe.Texts;
    t.eq([texts.LevelUp, texts.FavorTitle, texts.Favor],
        ["Новый уровень", "Выбери склонности",
         "Что он любит развивать, а что нет? Это на всю жизнь!"]);
    local tip = @(_mod, _id) ::TooltipScreen.getTooltipEvents().onQueryMSUTooltipData({
        modId = "mod_msu", elementId = "ModSettings.Element.Tooltip"
        elementModId = _mod, settingsElementId = _id
    })[1].text;
    t.eq(tip("mod_vibe", "level_up"),
        "На экране персонажа предлагает карты на выбор при новом уровне.");
    t.eq(tip("mod_random_perk", "choices"), "Сколько навыков предлагается за раз.\n\n"
        + "[color=#8f1e1e]Заблокировано[/color]\nThe Rogue Vibe решает по чертам бойца");
    t.eq(::RandomPerk.Mod.ModSettings.getSetting("choices").isLocked(), true);
});

test("ru: Resilient, Nine Lives and Indomitable", function (t) {
    foreach (id in ["hold_out" "nine_lives" "indomitable"]) {
        local text = strip(::Const.Perks.findById("perk." + id).Tooltip);
        t.probe(id, text);
        t.eq([id, hasLatin(split(text, "\n").top())], [id, false], text);
    }
    t.eq(::Rosetta._("[color=#1e468f]Саид[/color] resisted the effect!"),
        "[color=#1e468f]Саид[/color] сопротивляется эффекту!");
});

test("ru: Eagle Eyes and Night Owl", function (t) {
    foreach (name in ["eagle_eyes" "night_owl"]) {
        local lines = ::Rosetta.translateTooltip(::new("scripts/skills/traits/" + name + "_trait")
            .getTooltip()).map(@(line) strip(line.text));
        t.probe(name, lines);
        t.eq(lines.filter(@(_, text) hasLatin(text)), []);
    }
});
