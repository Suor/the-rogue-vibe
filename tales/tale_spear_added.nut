// A campaign gets Vibe with throwing spears already in it, saved with no ammo
// mode: campaign seed=bbtest-battle
// stages: old -> dev
// mods: mod_reforged stdlib@dev
//       dev: mod_vibe@dev

stage("old", function () {
    test("a company with a throwing spear", function (t) {
        ::Tales.equip(t.roster()[0], "scripts/items/weapons/throwing_spear");
        t.save("spear");
    });
});

test("an old throwing spear can be thrown", function (t) {
    yield t.load("spear");
    local spear = t.roster()[0].getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
    t.eq([spear.getID(), spear.getAmountString()], ["weapon.throwing_spear", "1/1"]);
});
