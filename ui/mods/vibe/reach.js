(function () {
    // Reforged shows reach in the morale bars, its keys pointing to morale bring morale back
    Asset.rf_Reach = Asset.ICON_MORALE;
    ProgressbarStyleIdentifier.rf_Reach = ProgressbarStyleIdentifier.Morale;
    ProgressbarValueIdentifier.rf_Reach = ProgressbarValueIdentifier.Morale;
    ProgressbarValueIdentifier.rf_ReachMax = ProgressbarValueIdentifier.MoraleMax;
    ProgressbarValueIdentifier.rf_ReachLabel = ProgressbarValueIdentifier.MoraleLabel;

    function bindMorale(_row, _entityId) {
        var data = {contentType: 'ui-element', elementId: _row.TooltipId};
        if (_entityId !== undefined) data.entityId = _entityId;
        _row.Row.unbindTooltip();
        _row.Row.bindTooltip(data);
    }

    var Stats = CharacterScreenStatsModule.prototype;
    var setProgressbarValues = Stats.setProgressbarValues;
    Stats.setProgressbarValues = function (_data) {
        setProgressbarValues.call(this, _data);
        var bro = this.mDataSource.getSelectedBrother();
        if (bro === null) return;
        bindMorale(this.mLeftStatsRows.Morale, bro[CharacterScreenIdentifier.Entity.Id]);
    };

    var TurnBar = TacticalScreenTurnSequenceBarModule.prototype;
    var bindTooltips = TurnBar.bindTooltips;
    TurnBar.bindTooltips = function () {
        bindTooltips.call(this);
        bindMorale(this.mLeftStatsRows.Morale);
    };

    // MSU encodes links, each char is its three-digit code
    var reachLink = 'Concept.Reach'.split('').map(function (char) {
        return ('00' + char.charCodeAt(0)).slice(-3);
    }).join('');

    function isAboutReach(_entry) {
        if (!_entry || !_entry.icon) return false;
        return _entry.icon.indexOf('ui/icons/rf_reach') >= 0
            || String(_entry.text).indexOf(reachLink) >= 0;
    }

    var buildFromData = TooltipModule.prototype.buildFromData;
    TooltipModule.prototype.buildFromData = function (_data, _shouldBeUpdated, _contentType) {
        if (jQuery.isArray(_data)) {
            _data = _data.filter(function (entry) { return !isAboutReach(entry); });
        }
        return buildFromData.call(this, _data, _shouldBeUpdated, _contentType);
    };
})();
