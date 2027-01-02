// mode: campaign seed=bbtest-battle
// matrix: reforged, reforged_093, hardened
// mods: mod_vibe@dev stdlib@dev
//       reforged: mod_reforged
//       reforged_093: mod_reforged@sha:9ae6f9ddfdd8
//       hardened: mod_reforged mod_hardened

// Spiders grow bigger and bite deeper by days, no more by how many are around

// Days of both stages against today, penetration and the limits of size. Hardened has its own
::__growth <- ::Hooks.hasMod("mod_hardened")
    ? [[9999, 9999, 0, 85, 95], [0, 9999, 0, 85, 95], [0, 0, 0, 85, 95]]
    : [[9999, 9999, 0, 70, 90], [0, 9999, 5, 77, 99], [0, 0, 10, 84, 108]];

test("spiders grow by days", function (t) {
    yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
        local days = ::Const.World.Scaling.Beasts, usual = clone days, got = t.state.got <- [];
        local tile = null, near = ::Tales.hostiles()[0].getTile();
        for (local i = 0; i < 6 && tile == null; i++)
            if (near.hasNextTile(i) && near.getNextTile(i).IsEmpty) tile = near.getNextTile(i);
        foreach (row in ::__growth) {
            days.WebknechtDamageIncreaseDay = row[0];
            days.WebknechtStatIncreaseDay = row[1];
            for (local i = 0; i < 20; i++) {
                local spider = ::Tactical.spawnEntity("scripts/entity/tactical/enemies/spider",
                                                      tile.Coords);
                local size = ::Math.round(spider.m.Size * 100);
                got.push([::Math.round(spider.getCurrentProperties().DamageDirectAdd * 100),
                          spider.getSkills().hasSkill("perk.rf_between_the_ribs"),
                          size >= row[3] && size <= row[4] ? "fits" : size]);
                spider.removeFromMap();
            }
        }
        foreach (key, day in usual) days[key] = day;
        ::Tales.killAll();
    }])});
    foreach (i, row in ::__growth) for (local j = 0; j < 20; j++)
        t.eq(t.state.got[i * 20 + j], [row[2], false, "fits"]);
});
