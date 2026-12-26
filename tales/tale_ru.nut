// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_reforged stdlib@dev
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

test("ru: polearm adjacency doesn't mention reach", function (t) {
    local bro = t.roster()[0];
    ::Tales.equip(bro, "scripts/items/weapons/billhook");
    local skill = bro.getSkills().getSkillByID("special.rf_polearm_adjacency");
    local texts = skill.getTooltip().filter(@(_, e) e.id == 10).map(@(e) strip(e.text));
    t.eq(texts, ["-10% шанс попасть по рядом стоящему противнику"]);
});

test("ru: luck in the combat log and the battle results", function (t) {
    local name = "[color=#1e468f]Саид[/color]";
    t.eq([
        "Lucky! " + name + " cheats death"
        "Lucky! " + name + " gets extra loot"
        "Lucky! Саид found: Нож"
    ].map(::Rosetta._), [
        "Повезло! " + name + " обманул смерть"
        "Повезло! " + name + " добыл больше трофеев"
        "Повезло! Саид нашёл: Нож"
    ]);
});
