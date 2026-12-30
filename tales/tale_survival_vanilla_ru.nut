// mode: campaign seed=bbtest-battle
// mods: mod_vibe_vanilla stdlib@dev mod_rosetta@dev mod_modern_hooks
// langs: ru

test("ru: vanilla texts of Resilient and Nine Lives", function (t) {
    local last = @(_id) split(::Const.Perks.LookupMap[_id].Tooltip, "\n").top();
    local good = @(s) "[color=" + ::Const.UI.Color.PositiveValue + "]" + s + "[/color]";
    t.eq([last("perk.hold_out"), last("perk.nine_lives")], [
        "Даёт " + good("33%") + " шанс полностью избежать отрицательного эффекта, "
            + "в том числе сети, паутины и корней."
        "Если персонаж повержен, шанс выжить с увечьем не ниже " + good("61%")
            + ", кроме случаев жестокого добивания."
    ]);
});
