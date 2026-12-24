(function () {
    var createDIV = CharacterScreen.prototype.createDIV;
    CharacterScreen.prototype.createDIV = function (_parentDiv) {
        createDIV.call(this, _parentDiv);
        if (window.innerHeight >= 1024) this.mContainer.addClass('large');
    };
})();
