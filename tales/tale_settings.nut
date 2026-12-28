// mode: campaign
// stages: before -> with
// mods: mod_random_perk@dev mod_msu stdlib@dev
//       with: mod_vibe@dev mod_reforged

// MSU keeps settings on disk and gives them back at the next start

local choices = @() ::RandomPerk.Mod.ModSettings.getSetting("choices");

stage("before", function () {
    test("Random Perk's choices changed before Vibe is added", function (t) {
        choices().set(4);
        t.eq(::MSU.Mod.PersistentData.readFile("ModSettings").mod_random_perk.choices, 4);
    });
});

test("Vibe locks Random Perk's choices, the changed ones too", function (t) {
    t.eq([choices().getValue(), choices().isLocked()], [4, true]);
});
