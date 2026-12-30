// The last step of a new campaign: how to play it
(function () {
    var Menu = NewCampaignMenuModule.prototype;

    function createCheckbox(_parent, _id, _name, _isChecked) {
        var control = $('<div class="control"/>').appendTo(_parent);
        var checkbox = $('<input type="checkbox"/>').attr({id: _id, checked: _isChecked})
            .appendTo(control);
        $('<label class="text-font-normal font-color-subtitle"/>').attr('for', _id).text(_name)
            .appendTo(control);
        return checkbox.iCheck({
            checkboxClass: 'icheckbox_flat-orange',
            radioClass: 'iradio_flat-orange',
            increaseArea: '30%'
        });
    }

    var buildPanels = Menu.buildPanels;
    Menu.buildPanels = function (_container) {
        buildPanels.call(this, _container);
        var self = this;
        var panel = this.mVibePanel = $('<div class="vibe-modes display-none"/>')
            .appendTo(_container);
        var row = $('<div class="row"/>').appendTo($('<div class="column"/>').appendTo(panel));
        $('<div class="title title-font-big font-color-title"/>').text('How to Play').appendTo(row);
        var describe = function (_text) {
            $('<div class="description text-font-medium font-color-description"/>').text(_text)
                .appendTo(row);
        };

        this.mVibeAutoBattle = createCheckbox(row, 'cb-vibe-auto-battle', 'Auto-Battle', true);
        describe('Let your men fight on their own, use Autopilot for that. There are 4 more'
            + ' of them in the company and in battle, and perks come for 3 more levels.');
        this.mVibeOath = createCheckbox(row, 'cb-vibe-oath',
            'I take an oath to not micro my men', false);
        this.mVibeOath.closest('.control').addClass('vibe-oath');
        this.mVibeRogueLevelUp = createCheckbox(row, 'cb-vibe-rogue-level-up', 'Rogue Level Up',
            true);
        describe('A level up is a choice of cards, each a perk and attributes.'
            + ' Perks come for 1 more level.');

        this.mVibeAutoBattle.add(this.mVibeOath).on('ifChanged', function () {
            self.updateVibeOath();
        });
    };
    Menu.updateVibeOath = function () {
        var isAuto = this.mVibeAutoBattle.is(':checked');
        this.mVibeOath.closest('.control').css('visibility', isAuto ? '' : 'hidden');
        this.mStartButton.enableButton(!isAuto || this.mVibeOath.is(':checked'));
    };
    Menu.showVibePanel = function () {
        this.resetPanels();
        this.mVibePanel.addClass('display-block').removeClass('display-none');
        this.mStartButton.changeButtonText(this.mVibeStart);
        this.updateVibeOath();
    };

    var resetPanels = Menu.resetPanels;
    Menu.resetPanels = function () {
        resetPanels.call(this);
        this.mVibeNext = this.mStartButton.text();
        this.mVibePanel.addClass('display-none').removeClass('display-block');
    };
    var showDifficulty = Menu.showDifficultySelectionPanel;
    Menu.showDifficultySelectionPanel = function () {
        showDifficulty.call(this);
        // The game's own words, translated or not
        this.mVibeStart = this.mStartButton.text();
        this.mStartButton.changeButtonText(this.mVibeNext);
    };
    var next = Menu.footerStartAction;
    Menu.footerStartAction = function () {
        if (this.mVibePanel.hasClass('display-block')) this.notifyBackendStartButtonPressed();
        else if (this.mDifficultySelectionPanel.hasClass('display-block')) this.showVibePanel();
        else next.call(this);
    };
    var previous = Menu.footerCancelAction;
    Menu.footerCancelAction = function () {
        if (this.mVibePanel.hasClass('display-block')) this.showDifficultySelectionPanel();
        else previous.call(this);
    };

    var collectSettings = Menu.collectSettings;
    Menu.collectSettings = function () {
        var settings = collectSettings.call(this);
        settings.vibe = {
            AutoBattle: this.mVibeAutoBattle.is(':checked'),
            RogueLevelUp: this.mVibeRogueLevelUp.is(':checked')
        };
        return settings;
    };
})();
