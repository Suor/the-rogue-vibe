::Vibe.mh.hook("scripts/skills/traits/lucky_trait", function (q) {
    q.getTooltip = @(__original) function () {
        local ret = __original();
        ret.push({
            id = 10
            type = "text"
            icon = "ui/icons/special.png"
            text = "Better chances here and there"
        });
        return ret;
    }
});

if (::Hooks.hasMod("backgroundBonuses")) {
    local copy = @(_attributes) _attributes.map(@(values) clone values);
    local function total(_attributes) {
        local sum = 0;
        foreach (values in _attributes) foreach (value in values) sum += value;
        return sum;
    }

    // Gamblers roll a die for their attributes on level up, lucky ones take the best of two
    ::Vibe.mh.hook("scripts/skills/backgrounds/gambler_background", function (q) {
        q.onUpdateLevel = @(__original) function () {
            local actor = getContainer().getActor();
            if (!actor.getSkills().hasSkill("trait.lucky")) return __original();

            local before = copy(actor.m.Attributes);
            __original();
            local first = actor.m.Attributes;
            actor.m.Attributes = before;
            __original();
            if (total(first) > total(actor.m.Attributes)) actor.m.Attributes = first;
        }
    });
}
