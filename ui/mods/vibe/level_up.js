// Level up is a choice of cards, each a perk and attributes to raise, made on top of Random Perk
(function () {
    var FAVORED = 5, EXCLUDED = 0.2, VETERAN_LEVEL = 15;

    var Perks = CharacterScreenPerksModule.prototype;
    var Header = CharacterScreenLeftPanelHeaderModule.prototype;

    // Other mods change it, Bro Studio does it each time the screen is shown
    function upsCount() { return Constants.Game.MAX_STATS_INCREASE_COUNT; }

    function headerOf(_perks) {
        return _perks.mParent.mParent.mCharacterPanelModule.mCharacterPanelHeaderModule;
    }

    // Rows of the usual level up dialog, by an index in Const.Attributes
    function attributesOf(_perks) {
        var header = headerOf(_perks);
        var left = header.mLevelUpLeftStatsRows, right = header.mLevelUpRightStatsRows;
        return [left.Hitpoints, left.Bravery, left.Fatigue, left.Initiative,
                right.MeleeSkill, right.RangeSkill, right.MeleeDefense, right.RangeDefense];
    }

    // By attribute or null
    function rollsOf(_perks) {
        var levelUp = _perks.mDataSource.getSelectedBrother().character.levelUp;
        return levelUp && attributesOf(_perks).map(function (a) {
            return levelUp[a.StatValueIdentifier];
        });
    }

    function save(_perks) {
        var brother = _perks.mDataSource.getSelectedBrother();
        SQ.call(_perks.mDataSource.mSQHandle, 'onVibeLevelUpSave',
            [brother.id, brother.vibe.Favor, brother.vibe.Ups, brother.vibe.Draft]);
    }

    function deal(_rolls, _vibe) {
        // Only veteran rolls go under the usual minimums, all start from 1
        var veteran = _rolls.some(function (roll, i) { return roll < _vibe.Mins[i]; });
        var weights = _rolls.map(function (roll, i) {
            return (veteran ? roll : roll - _vibe.Mins[i] + 1)
                * ({'+': FAVORED, '-': EXCLUDED}[_vibe.Favor.charAt(i)] || 1);
        });
        var pool = _rolls.map(function (_, i) { return {Perk: {ID: i}}; });
        return RandomPerk.sample(pool, upsCount(), weights).map(function (a) { return a.Perk.ID; })
            .sort().join(',');
    }

    RandomPerk.choices = function (_brother) { return _brother.vibe.Choices; };

    // Perks are chosen by cards only
    Perks.isRandomPerkCandidate = Perks.isPerkUnlockable;
    Perks.isPerkUnlockable = function () { return false; };

    Perks.canRollRandomPerk = function () {
        return this.mDataSource.isInStashMode()
            && (rollsOf(this) !== null || this.getRandomPerkCandidates().length > 0);
    };

    var roll = Perks.rollRandomPerk;
    Perks.rollRandomPerk = function (_noCards) {
        if (this.mRandomPerkRoll || !this.canRollRandomPerk()) return;
        if (!this.isVisible()) this.mParent.mHeaderModule.mSwitchToPerksButton.click();

        var vibe = this.mDataSource.getSelectedBrother().vibe;
        if (rollsOf(this) && !vibe.Favor) return this.showVibeFavor();
        if (this.getRandomPerkCandidates().length > 0) return roll.call(this, _noCards);
        // All the attributes at once leave nothing to choose from
        var choices = upsCount() < rollsOf(this).length ? vibe.Choices : 1, cards = [];
        while (cards.length < choices) cards.push({});
        this.showRandomPerkCards(cards, vibe.Ups !== '');
    };

    var showCards = Perks.showRandomPerkCards;
    Perks.showRandomPerkCards = function (_cards, _instant) {
        var brother = this.mDataSource.getSelectedBrother(), vibe = brother.vibe;
        var rolls = rollsOf(this), header = headerOf(this);
        // Fewer perks left than cards
        for (var j = 0; _cards.length < vibe.Choices && _cards[0].Perk; j++)
            _cards.push($.extend({}, _cards[j]));
        if (rolls) {
            var ups = vibe.Ups.split(';');
            if (!vibe.Ups || ups.length != _cards.length
                    || ups[0].split(',').length != upsCount()) {
                ups = [];
                for (var tries = 0; ups.length < _cards.length; tries++) {
                    var dealt = deal(rolls, vibe), perk = _cards[ups.length].Perk;
                    // The same cards would be no choice
                    var same = ups.some(function (u, i) {
                        return u == dealt && _cards[i].Perk === perk;
                    });
                    if (!same || tries > 1000) ups.push(dealt);
                }
                vibe.Ups = ups.join(';');
                save(this);
            }
            var attributes = attributesOf(this);
            _cards.forEach(function (card, i) {
                card.Ups = ups[i].split(',').map(function (a) {
                    return {Attribute: attributes[a], Value: rolls[a]};
                });
            });
        }
        RandomPerk.Title = vibe.Texts.LevelUp;
        showCards.call(this, _cards, _instant);

        // What the level has changed, other mods add it to the usual dialog
        if (!brother.levelUpChanges || !header.levelUpAddBlock) return;
        var popup = $('.random-perk-popup'), changes = $('<div class="vibe-changes"/>');
        brother.levelUpChanges.forEach(function (line) {
            header.levelUpAddBlock(changes, brother.id, line);
        });
        popup.find('.random-perk-cards').after(changes);
        popup.centerPopupDialogWithinParent();
    };

    var createCard = RandomPerk.createCard;
    RandomPerk.createCard = function (_card) {
        var card = createCard.call(this, _card);
        if (!_card.Ups) return card;
        var ups = $('<div class="vibe-ups title-font-normal font-bold font-color-ink"/>');
        _card.Ups.forEach(function (up) {
            $('<div class="vibe-up"/>').text('+' + up.Value)
                .prepend($('<img/>').attr('src', up.Attribute.IconPath)).appendTo(ups);
        });
        card.find('.top-ornament').after(ups);
        return card.toggleClass('vibe-no-perk', !_card.Perk);
    };

    var takeCard = Perks.takeRandomPerkCard;
    Perks.takeRandomPerkCard = function (_card) {
        if (_card.Ups) {
            var values = {};
            attributesOf(this).forEach(function (a) { values[a.StatValueIdentifier] = 0; });
            _card.Ups.forEach(function (up) {
                values[up.Attribute.StatValueIdentifier] = up.Value;
            });
            this.mDataSource.getSelectedBrother().vibe.Ups = '';
            save(this);
            // Before the perk: Gifted puts its rolls ahead of these
            this.mDataSource.commitLevelUpStats(null, values);
        }
        takeCard.call(this, _card);
    };

    // The usual level up dialog with a choice in place of the rolls: excluded, neutral, favored
    var SIGNS = [{Sign: '-', Icon: 'ui/icons/cancel.png'}, {Sign: '0', Text: '~'},
                 {Sign: '+', Icon: 'ui/buttons/time_fast.png'}];
    Perks.showVibeFavor = function () {
        var self = this, source = this.mDataSource, vibe = source.getSelectedBrother().vibe;
        var favor = (vibe.Draft || '00000000').split('');
        var close = function (_dialog) {
            _dialog.destroyPopupDialog();
            source.notifyBackendPopupDialogIsVisible(false);
        };

        source.notifyBackendPopupDialogIsVisible(true);
        var dialog = $('.character-screen').createPopupDialog(vibe.Texts.FavorTitle, null, null,
            'vibe-favor-popup');
        dialog.addPopupDialogSubHeader($('<div class="vibe-favor-text text-font-normal'
            + ' font-color-description"/>').text(vibe.Texts.Favor));
        dialog.addPopupDialogOkButton(function (_dialog) {
            vibe.Favor = favor.join('');
            vibe.Draft = '';
            save(self);
            close(_dialog);
            self.rollRandomPerk();
        });
        dialog.addPopupDialogCancelButton(close);
        var content = headerOf(this).createLevelUpDialogContent();
        // Shown under the cards
        content.find('.changes').remove();
        dialog.addPopupDialogContent(content);

        attributesOf(this).forEach(function (a, i) {
            var box = a.Button.parent().empty();
            SIGNS.forEach(function (s) {
                var layout = $('<div class="vibe-favor-button"/>').appendTo(box);
                layout.createTextButton(s.Text, function (_button) {
                    favor[i] = s.Sign;
                    vibe.Draft = favor.join('');
                    save(self);
                    box.find('.ui-control').removeClass('is-active');
                    _button.addClass('is-active');
                }, s.Icon ? '' : 'vibe-neutral font-bold', 8, s.Icon && Path.GFX + s.Icon)
                    .toggleClass('is-active', favor[i] == s.Sign);
            });
        });
    };

    var createPerks = Perks.createDIV;
    Perks.createDIV = function (_parentDiv) {
        createPerks.call(this, _parentDiv);
        var self = this;
        this.mVibeOnKey = function (_event) {
            if (!MSU.Keybinds.isKeybindPressed('mod_vibe', 'level_up', _event)) return;
            if (!self.mContainer.is(':visible') || $('.popup-dialog').length > 0) return;
            self.rollRandomPerk();
        };
        $(document).on('keyup', this.mVibeOnKey);
    };
    var destroyPerks = Perks.destroyDIV;
    Perks.destroyDIV = function () {
        $(document).off('keyup', this.mVibeOnKey);
        destroyPerks.call(this);
    };

    var createHeader = Header.createDIV;
    Header.createDIV = function (_parentDiv) {
        createHeader.call(this, _parentDiv);
        var self = this;
        [this.mLevelContainer, this.mXPProgressbar].forEach(function (control) {
            control.off('click').click(function () {
                if (!$(this).hasClass('is-clickable')) return;
                self.mParent.mParent.mRightPanelModule.mPerksModule.rollRandomPerk();
            });
        });
    };

    var setXP = Header.setXP;
    Header.setXP = function (_xp, _xpMax, _level, _hasLevelUp) {
        setXP.call(this, _xp, _xpMax, _level, _hasLevelUp);
        this.mXPProgressbar.toggleClass('xp-paragon', _level >= VETERAN_LEVEL);
    };
})();
