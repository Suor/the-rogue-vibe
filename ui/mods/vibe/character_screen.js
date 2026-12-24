(function () {
    // Large when the frame, the lower 873 of 997 px, fits. Its bottom stays on the screen,
    // so the statues' heads are what gets cut
    var show = CharacterScreen.prototype.show;
    CharacterScreen.prototype.show = function (_data) {
        var height = window.innerHeight, large = height >= 873;
        this.mContainer.toggleClass('large', large);
        this.mCharacterScreenStatuetes.css('bottom',
            large ? Math.max(0, (height - 997) / 2) : '');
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
