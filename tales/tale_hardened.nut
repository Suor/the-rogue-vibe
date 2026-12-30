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

test("Hardened's own perks named as reach ones stay", function (t) {
    local groups = {
        "perk.rf_formidable_approach": "pg.rf_power", "perk.rf_sweeping_strikes": "pg.rf_power",
        "perk.rf_whirling_death": "pg.rf_flail", "perk.rf_rattle": "pg.rf_hammer",
        "perk.reach_advantage": "pg.rf_power"
    };
    local found = {};
    foreach (id, group in groups)
        found[id] <- ::DynamicPerks.PerkGroups.findById(group).hasPerk(id);
    t.eq(found, {
        "perk.rf_formidable_approach": true, "perk.rf_sweeping_strikes": true,
        "perk.rf_whirling_death": true, "perk.rf_rattle": true, "perk.reach_advantage": false
    });
});
