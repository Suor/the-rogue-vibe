// Test-only: loads vibe/survival as the mod does, but without Reforged, which the mod requires
::Vibe <- {ID = "mod_vibe_vanilla", Version = "0.1.0"};
local mod = ::Vibe.mh <- ::Hooks.register(::Vibe.ID, ::Vibe.Version, "Vibe in vanilla (bbtales)");
mod.queue(">stdlib", ">mod_rosetta", function () {
    ::include("vibe/rosetta_ru");
    ::include("vibe/survival");
});
mod.queue(@() ::Vibe.describeSurvival(), ::Hooks.QueueBucket.FirstWorldInit);
