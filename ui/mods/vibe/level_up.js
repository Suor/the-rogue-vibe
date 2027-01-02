// Level up is a choice of cards, each a perk and attributes to raise, made on top of Random Perk
(function () {
    var FAVORED = 6, NEGLECTED = 1 / 9;

    var Perks = CharacterScreenPerksModule.prototype;
    var Header = CharacterScreenLeftPanelHeaderModule.prototype;

    // Otherwise level ups and Random Perk are left as they are
    function isRogue(_module) {
        var brother = _module.mDataSource.getSelectedBrother();
        return !!brother && brother.vibe.RogueLevelUp;
    }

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
                * ({'+': FAVORED, '-': NEGLECTED}[_vibe.Favor.charAt(i)] || 1);
        });
        var pool = _rolls.map(function (_, i) { return {Perk: {ID: i}}; });
        return RandomPerk.sample(pool, upsCount(), weights).map(function (a) { return a.Perk.ID; })
            .sort().join(',');
    }

    // Perks growing with an attribute or raising it, by an index in Const.Attributes
    var PERKS = [
        ['perk.colossus', 'perk.nimble', 'perk.rf_poise', 'perk.rf_fruits_of_labor',
         'perk.hackflows.flesh_on_the_bones'],
        ['perk.fortified_mind', 'perk.fearsome', 'perk.rally_the_troops', 'perk.rf_battle_fervor',
         'perk.rf_bulwark', 'perk.rf_decisive', 'perk.rf_family_pride'],
        ['perk.battle_forged', 'perk.brawny', 'perk.rf_bulwark', 'perk.hackflows.full_force',
         'perk.battle_flow', 'perk.hackflows.battle_flow',
         'perk.rf_fresh_and_furious', 'perk.rf_fruits_of_labor', 'perk.rf_wears_it_well'],
        ['perk.nimble', 'perk.dodge', 'perk.relentless', 'perk.overwhelm',
         'perk.rf_poise', 'perk.rf_skirmisher',
         'perk.rf_calculated_strikes', 'perk.rf_tempo', 'perk.rf_swordmaster_blade_dancer',
         'perk.rf_decisive', 'perk.rf_the_rush_of_battle', 'perk.rf_unstoppable'],
        // And all the melee ones, then the ranged ones
        ['pg.rf_swordmaster', 'perk.rf_fencer', 'perk.rf_professional'],
        [],
        ['perk.shield_expert', 'perk.underdog', 'perk.taunt', 'perk.reach_advantage',
         'perk.rf_exploit_opening', 'perk.rf_rebuke'],
        ['perk.anticipation', 'perk.rf_entrenched'],
    ];
    var MELEE = 4, RANGED = 5;

    // 1 for a perk of a favored attribute, -1 of a neglected one, 0 of both or none
    function inclination(_perk, _favor) {
        var ids = [_perk.ID].concat(_perk.PerkGroupIDs || []);
        var signs = PERKS.map(function (perks, i) {
            var its = ids.some(function (id) { return perks.indexOf(id) >= 0; })
                || i == MELEE && RandomPerk.isIn(_perk, 'melee')
                || i == RANGED && RandomPerk.isIn(_perk, 'ranged');
            return its ? _favor.charAt(i) : '';
        }).join('');
        return (signs.indexOf('+') >= 0) - (signs.indexOf('-') >= 0);
    }

    // What he's inclined to says more than his skills
    function styleOf(_favor, _style) {
        var order = '-0+', melee = _favor.charAt(MELEE), ranged = _favor.charAt(RANGED);
        if (melee == ranged) return melee == '+' ? '' : _style;
        return order.indexOf(melee) > order.indexOf(ranged) ? 'melee' : 'ranged';
    }

    // Set for a perk being weighted
    var inclined = 0;
    var weightOf = Perks.getRandomPerkWeight;
    Perks.getRandomPerkWeight = function (_perk) {
        var brother = this.mDataSource.getSelectedBrother(), favor = brother.vibe.Favor;
        if (!isRogue(this) || !favor || !MSU.getSettingValue(RandomPerk.ID, 'special'))
            return weightOf.call(this, _perk);
        var state = RandomPerk.state(brother);
        state.Style = styleOf(favor, state.Style);
        var sign = inclined = inclination(_perk, favor);
        var weight = weightOf.call(this, _perk);
        inclined = 0;
        return sign < 0 ? weight / 2 : weight;
    };
    // Goes under the same limit as the bonuses for the perks taken
    var favorOf = RandomPerk.favorOf;
    RandomPerk.favorOf = function (_perk, _taken) {
        return favorOf(_perk, _taken) + (inclined > 0 ? 1 : 0);
    };

    var choicesOf = RandomPerk.choices;
    RandomPerk.choices = function (_brother) {
        return _brother.vibe.RogueLevelUp ? _brother.vibe.Choices : choicesOf(_brother);
    };

    // Perks are chosen by cards only
    var isUnlockable = Perks.isRandomPerkCandidate = Perks.isPerkUnlockable;
    Perks.isPerkUnlockable = function (_perk) {
        return !isRogue(this) && isUnlockable.call(this, _perk);
    };

    var canRoll = Perks.canRollRandomPerk;
    Perks.canRollRandomPerk = function () {
        if (!isRogue(this)) return canRoll.call(this);
        return this.mDataSource.isInStashMode()
            && (rollsOf(this) !== null || this.getRandomPerkCandidates().length > 0);
    };

    var roll = Perks.rollRandomPerk;
    Perks.rollRandomPerk = function (_noCards) {
        if (!isRogue(this)) return roll.call(this, _noCards);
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
    var usualTitle = RandomPerk.Title;
    Perks.showRandomPerkCards = function (_cards, _instant) {
        RandomPerk.Title = usualTitle;
        if (!isRogue(this)) return showCards.call(this, _cards, _instant);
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

    // Attributes he is inclined to or against are marked on the character screen
    var ICONS = {'-': 'ui/mods/vibe/neglected.png', '+': 'ui/buttons/time_fast.png'};
    var ATTRIBUTES = ['Hitpoints', 'Bravery', 'Fatigue', 'Initiative',
                      'MeleeSkill', 'RangeSkill', 'MeleeDefense', 'RangeDefense'];
    var Stats = CharacterScreenStatsModule.prototype;
    // The same order as in inclinations, all the rest goes after
    var createStats = Stats.createDIV;
    Stats.createDIV = function (_parentDiv) {
        createStats.call(this, _parentDiv);
        var rows = this.mLeftStatsRows;
        [rows.Initiative, rows.Fatigue, rows.Bravery, rows.Hitpoints].forEach(function (row) {
            row.Row.parent().prepend(row.Row);
        });
    };
    Stats.markVibeFavor = function () {
        var brother = this.mDataSource.getSelectedBrother();
        // Ultra Bros moves attributes between the columns
        var rows = $.extend({}, this.mLeftStatsRows, this.mMiddleStatsRows);
        this.mContainer.find('.vibe-favor-mark').remove();
        ATTRIBUTES.forEach(function (name, i) {
            var icon = brother && ICONS[brother.vibe.Favor.charAt(i)];
            if (icon) $('<img class="vibe-favor-mark"/>').attr('src', Path.GFX + icon)
                .appendTo(rows[name].Progressbar.parent());
        });
    };
    var setStats = Stats.setProgressbarValues;
    Stats.setProgressbarValues = function (_data) {
        setStats.call(this, _data);
        this.markVibeFavor();
    };

    // The usual level up dialog with a rocker in place of the rolls,
    // pushed left to neglect, right to favor, in the middle or once more to level it
    var SIGNS = ['-', '0', '+'];
    var TILTS = {'-': 'left', '0': 'level', '+': 'right'};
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
            self.mParent.mParent.mCharacterPanelModule.mStatsModule.markVibeFavor();
            close(_dialog);
            self.rollRandomPerk();
        });
        dialog.addPopupDialogCancelButton(close);
        var content = headerOf(this).createLevelUpDialogContent();
        // Shown under the cards
        content.find('.changes').remove();
        dialog.addPopupDialogContent(content);
        // Over the roster, his perks and attributes stay seen
        var box = dialog.find('.popup-dialog'), screen = $('.character-screen-container');
        var panel = screen.find('.right-panel-module'), from = dialog.offset();
        box.css({
            'margin-left': panel.offset().left - from.left + (panel.width() - box.width()) / 2,
            'margin-top': screen.offset().top - from.top + screen.height() - box.height()
        });

        attributesOf(this).forEach(function (a, i) {
            var box = a.Button.parent().empty(), meter = a.Progressbar.parent(), row = box.parent();
            // Over a button it covers the rows above
            row.unbindTooltip();
            [row.children('img:first'), meter].forEach(function (part) {
                part.bindTooltip({contentType: 'ui-element', elementId: a.TooltipId});
            });
            var rocker = $('<div class="vibe-rocker"/>').appendTo(box);
            var tilt = function (_tilt) {
                rocker.attr({'data-sign': favor[i], 'data-tilt': _tilt || TILTS[favor[i]]});
            };
            tilt();
            SIGNS.forEach(function (sign) {
                var side = $('<div class="side"/>').appendTo(rocker).click(function () {
                    var was = favor[i];
                    favor[i] = was == sign ? '0' : sign;
                    vibe.Draft = favor.join('');
                    save(self);
                    tilt();
                    if (favor[i] != was)
                        SQ.call(source.mSQHandle, 'onVibeRocker',
                                [favor[i] == '0' ? 'level' : 'push']);
                }).hover(function () {
                    // Gives a bit to where a push will move it
                    var to = sign == '0' ? favor[i] : sign;
                    tilt(to != '0' && (sign == '0' || favor[i] != sign) && TILTS[to] + '_half');
                }, function () { tilt(); });
                if (ICONS[sign]) $('<img/>').attr('src', Path.GFX + ICONS[sign])
                    .addClass(sign == '+' ? 'favor' : 'neglect').appendTo(side);
            });
        });
    };

    var createPerks = Perks.createDIV;
    Perks.createDIV = function (_parentDiv) {
        createPerks.call(this, _parentDiv);
        var self = this;
        this.mVibeOnKey = function (_event) {
            if (!MSU.Keybinds.isKeybindPressed('mod_vibe', 'level_up', _event)) return;
            if (!isRogue(self) || !self.mContainer.is(':visible')) return;
            if ($('.popup-dialog').length > 0) return;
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
            var usual = $._data(control[0], 'events').click[0].handler;
            control.off('click').click(function () {
                if (!isRogue(self)) return usual.apply(this, arguments);
                if (!$(this).hasClass('is-clickable')) return;
                self.mParent.mParent.mRightPanelModule.mPerksModule.rollRandomPerk();
            });
        });
    };

    var setXP = Header.setXP;
    Header.setXP = function (_xp, _xpMax, _level, _hasLevelUp) {
        setXP.call(this, _xp, _xpMax, _level, _hasLevelUp);
        this.mXPProgressbar.toggleClass('xp-paragon',
            _level >= this.mDataSource.getSelectedBrother().vibe.LastPerkLevel);
    };
})();
