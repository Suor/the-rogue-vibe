// mode: campaign seed=bbtest-battle
// stages: before -> with
// mods: mod_bro_studio@dev stdlib@dev mod_reforged mod_random_perk@dev
//       with: mod_vibe@dev

local settings = @() ::BroStudio.Mod.ModSettings;
local ids = ["perksVeteran" "attrsVeteran"];
local state = @() ids.map(@(id) [settings().getSetting(id).getValue(),
                                 settings().getSetting(id).isLocked()]);
local onDisk = @() ids.map(@(id)
    ::MSU.Mod.PersistentData.readFile("ModSettings").mod_bro_studio[id]);

stage("before", function () {
    test("the player has moved veteran levels, for all and in a campaign", function (t) {
        settings().getSetting("perksVeteran").set(12);
        settings().getSetting("attrsVeteran").set(13);
        t.eq(onDisk(), [12 13]);
    });
});

test("a campaign from before Vibe takes its veteran levels", function (t) {
    t.eq(state(), [[15, true], [15, true]]);
    t.eq(::RandomPerk.Mod.ModSettings.getSetting("choices").isLocked(), true);
    t.eq(onDisk(), [12 13], "kept for playing without Vibe");
});

test("campaigns played in different ways have veteran levels of their own", function (t) {
    t.save("both");
    ::Tales.Campaign.vibe <- {AutoBattle = false, RogueLevelUp = true};
    yield t.newCampaign();
    delete ::Tales.Campaign.vibe;
    t.eq(state(), [[12, true], [12, true]], "a new one with no auto-battle");
    t.save("manual");
    yield t.load("both");
    t.eq(state(), [[15, true], [15, true]], "back to the first");
    yield t.load("manual");
    t.eq(state(), [[12, true], [12, true]], "and to the second");
    t.eq(onDisk(), [12 13]);
});

test("perks come up to the last level of each mode", function (t) {
    foreach (mode in [[true, true, 15], [true, false, 14], [false, true, 12], [false, false, 11]]) {
        ::Vibe.setModes(mode[0], mode[1]);
        local bro = ::Tales.hire("farmhand_background"), got = [];
        bro.getSkills().removeByID("perk.student");
        bro.m.Level = 10;
        for (local level = 11; level <= mode[2] + 4; level++) {
            local points = bro.m.PerkPoints;
            bro.m.XP = ::Const.LevelXP[level - 1];
            bro.updateLevel();
            got.push(bro.m.PerkPoints - points);
        }
        // Reforged gives one each 4 veteran levels
        local expected = array(mode[2] - 10, 1);
        expected.extend([0 0 0 1]);
        t.eq(got, expected, "up to " + mode[2]);
    }
});
