(function () {
    var createDIV = CharacterScreen.prototype.createDIV;
    CharacterScreen.prototype.createDIV = function (_parentDiv) {
        createDIV.call(this, _parentDiv);
        if (window.innerHeight >= 1024) this.mContainer.addClass('large');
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
