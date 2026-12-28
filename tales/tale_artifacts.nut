// mode: campaign seed=bbtest-battle
// mods: mod_reforged mod_camps_and_artifacts@dev mod_vibe@dev stdlib@dev

test("artifact shields are as durable as in vanilla", function (t) {
    // condition before the roll, which may multiply it by 1.8 - 2
    foreach (name, was in {golden_round = 50, orc_heavy = 72, schract = 48, sipar = 60}) {
        local plain = 0, rolled = 0, odd = [];
        for (local i = 0; i < 40; i++) {
            local m = ::new("scripts/items/shields/artifact/artifact_" + name + "_shield").m;
            local got = m.ConditionMax;
            if (got == was) plain++;
            else if (got >= ::Math.floor(was * 1.8) && got <= was * 2) rolled++;
            else odd.push(got);
            if (m.Condition != got) odd.push([m.Condition, got]);
        }
        t.eq(odd, [], name);
        t.ok(plain > 0 && rolled > 0, name + " is rolled: " + plain + " plain, " + rolled);
    }
});
