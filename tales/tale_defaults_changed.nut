// mode: campaign seed=bbtest-battle
// mods: mod_vibe@dev mod_random_perk@dev mod_reforged stdlib@dev
//       mod_bro_studio@dev mod_elite_few@dev mod_perma_hackflow@dev

local traits = @() ::BroStudio.Mod.ModSettings.getSetting("traitsNum");
local masters = @() ::EliteFew.Mod.ModSettings.getSetting("multiplier");
local values = @() [traits().getValue(), masters().getValue()];

// What the settings screen sends as it's saved
local screen = ::MSU.SettingsScreen, save = screen.onSaveButtonPressed, shown = [];
local change = function (_data) {
    shown.push(values());
    save.call(this, {
        mod_bro_studio = {traitsNum = {type = "integer", value = 0}}
        mod_elite_few = {multiplier = {type = "integer", value = 7}}
    });
}

test("Vibe's defaults changed at a campaign start or later stay in it", function (t) {
    t.eq(values(), [1 4]);
    screen.onSaveButtonPressed = change;
    yield t.newCampaign();
    screen.onSaveButtonPressed = save;
    t.eq(shown[0], [1 4], "shown at the start");
    t.eq(values(), [0 7]);
    t.save("changed");
    masters().set(2, false, false);
    t.save("later");
    yield t.load("changed");
    t.eq(values(), [0 7]);
    yield t.load("later");
    t.eq(values(), [0 2]);
});

local talents = @(_id) ::BroStudio.Mod.ModSettings.getSetting("talents" + _id);
local got = @() [talents("Max").getValue(), talents("Chance").getValue()];
local start = function (_auto) {
    ::Tales.Campaign.vibe <- {AutoBattle = _auto, RogueLevelUp = true};
}

test("more talents go with auto-battle, the player's own numbers stay", function (t) {
    start(false);
    yield t.newCampaign();
    t.eq(got(), [3 50], "manual");
    t.save("manual");
    start(true);
    yield t.newCampaign();
    t.eq(got(), [4 60], "auto");
    t.save("auto");
    yield t.load("manual");
    t.eq(got(), [3 50], "manual loaded");
    yield t.load("auto");
    t.eq(got(), [4 60], "auto loaded");

    talents("Max").set(6, false, false);
    start(false);
    yield t.newCampaign();
    delete ::Tales.Campaign.vibe;
    t.eq(got(), [6 60], "the player's own");
});
