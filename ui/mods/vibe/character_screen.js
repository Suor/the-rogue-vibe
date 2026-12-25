(function () {
    // The largest whose frame fits. Its bottom stays on the screen,
    // so the statues' heads are what gets cut
    var sizes = [
        {name: 'large', frame: 873, full: 997},
        {name: 'medium', frame: 828, full: 952}
    ];
    var show = CharacterScreen.prototype.show;
    CharacterScreen.prototype.show = function (_data) {
        var height = window.innerHeight;
        var size = sizes.filter(function (s) { return height >= s.frame; })[0];
        this.mContainer.removeClass('taller large medium')
            .addClass(size ? 'taller ' + size.name : '');
        this.mCharacterScreenStatuetes.css('bottom',
            size ? Math.max(0, (height - size.full) / 2) : '');
        show.call(this, _data);
    };

    // The scrollbar narrows the rows, which may make it look needed: measure without it
    var Skills = CharacterScreenSkillsModule.prototype;
    var addSkills = Skills.addSkills;
    Skills.addSkills = function (_parentDiv, _brotherId, _data, _isSkill) {
        addSkills.call(this, _parentDiv, _brotherId, _data, _isSkill);
        this.mListContainer.find('.aciSb_bar_v').hide();
        this.mListContainer.find('.aciSb_cnt').css('width', '');
        this.mListContainer.trigger('update');
    };
})();
