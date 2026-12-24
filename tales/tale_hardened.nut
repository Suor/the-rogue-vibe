// mode: campaign seed=bbtest-xbe
// mods: mod_vibe@dev mod_hardened
// needs: worldgen

// Hardened has its own mechanics of the perks Vibe rewrites the texts of.
test("perk texts are Hardened's without reach", function (t) {
    local has = @(id, text) ::Const.Perks.findById(id).Tooltip.find(text) != null;
    t.eq({
        axe = has("perk.mastery.axe", "destroying shields")
        bolster = has("perk.rf_bolster", "Once per")
        ghostlike = has("perk.rf_ghostlike", "+15%")
        phalanx = has("perk.rf_phalanx", "does not expire at the start")
        shields = has("perk.shield_expert", "up to a minimum of 1")
    }, {axe = true, bolster = true, ghostlike = true, phalanx = true, shields = true}, "Hardened's");
    t.eq([has("perk.rf_phalanx", "per adjacent ally"), has("perk.shield_expert", "Enemies will never")],
        [false, false], "lines on reach");
});
