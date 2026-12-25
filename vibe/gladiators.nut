local mod = ::Vibe.mh;

local GLORIOUS = 15; // Percent
local traits = [
    "scripts/skills/traits/glorious_resolve_trait"
    "scripts/skills/traits/glorious_endurance_trait"
    "scripts/skills/traits/glorious_quickness_trait"
];

mod.hook("scripts/skills/backgrounds/gladiator_background", function (q) {
    q.onAdded = @(__original) function () {
        // The origin's background inherits this one, but the origin gives out the traits itself
        local isRecruit = m.IsNew && ClassName == "gladiator_background";
        __original();
        if (isRecruit && ::Math.rand(1, 100) <= GLORIOUS)
            getContainer().add(::new(traits[::Math.rand(0, traits.len() - 1)]));
    }
});

foreach (script in traits) {
    mod.hook(script, function (q) {
        q.getDescription = @(__original) function () {
            local ret = __original();
            if (::std.Util.isNull(getContainer())) return ret;
            if (getContainer().getActor().getFlags().get("IsPlayerCharacter")) return ret;
            // The rest is true for the origin's gladiators only: never desert, can't be dismissed
            local end = ret.find(".");
            return end == null ? ret : ret.slice(0, end + 1);
        }
    });
}
