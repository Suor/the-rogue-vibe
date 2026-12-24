// Vanilla values and methods, remembered before Reforged hooks them
local vanilla = ::Vibe.Vanilla <- {
    shields = {}  // class name -> stats
    methods = {}  // script -> name -> function
};
vanilla.ShieldStats <- ["Condition", "ConditionMax", "MeleeDefense", "RangedDefense",
                        "StaminaModifier"];

foreach (file in ::IO.enumerateFiles("scripts/items/shields")) {
    if (file.find("/named/") != null || file.find("/rf_") != null) continue;
    local name = split(file, "/").top();
    if (name == "shield") continue;

    ::Vibe.mh.hook(file, function (q) {
        q.create = @(__original) function () {
            __original();
            // A subclass calls it before setting its own values
            if (ClassName != name) return;
            local stats = vanilla.shields[name] <- {};
            foreach (key in vanilla.ShieldStats) stats[key] <- m[key];
        }
    });
}

local function remember(_script, _names) {
    local methods = vanilla.methods[_script] <- {};
    ::Vibe.mh.hook(_script, function (q) {
        foreach (name in _names) {
            local key = name;
            q[key] = function (__original) {
                methods[key] <- __original;
                return __original;
            }
        }
    });
}
remember("scripts/items/shields/named/named_shield", ["randomizeValues"]);
remember("scripts/skills/actives/split_shield", ["create", "getTooltip", "onUse"]);
remember("scripts/skills/actives/shieldwall", ["getTooltip"]);

::Vibe.restoreVanilla <- function (_script) {
    local methods = vanilla.methods[_script];
    ::Vibe.mh.hook(_script, function (q) {
        foreach (name, func in methods) {
            local method = func;
            q[name] = @() method;
        }
    });
}
