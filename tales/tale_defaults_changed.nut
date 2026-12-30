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
