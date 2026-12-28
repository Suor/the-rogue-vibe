(function () {
    var Panel = TacticalCombatResultScreenLootPanel.prototype;

    var assignItemToSlot = Panel.assignItemToSlot;
    Panel.assignItemToSlot = function (_owner, _slot, _item) {
        assignItemToSlot.call(this, _owner, _slot, _item);
        _slot.toggleClass('vibe-lucky', !!_item && _item.vibeLucky === true);
    };

    var removeItemFromSlot = Panel.removeItemFromSlot;
    Panel.removeItemFromSlot = function (_slot) {
        removeItemFromSlot.call(this, _slot);
        _slot.removeClass('vibe-lucky');
    };
})();
