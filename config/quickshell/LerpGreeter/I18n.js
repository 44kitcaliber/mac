.pragma library

var translations = {
    ru: {
        "Enter Password": "Введите пароль",
        "Your password is required to log in": "Для входа требуется пароль",
        "Caps Lock is on": "Включён Caps Lock",
        "Username": "Имя пользователя",
        "Other…": "Другой…",
        "Session": "Сеанс",
        "Keyboard Layout": "Раскладка клавиатуры",
        "More Layouts": "Другие раскладки",
        "Accessibility": "Специальные возможности",
        "High Contrast": "Высокий контраст",
        "Large Text": "Крупный текст",
        "Reduce Motion": "Уменьшить движение",
        "Magnifier": "Лупа",
        "Off": "Выкл",
        "On-Screen Keyboard": "Экранная клавиатура",
        "Screen Reader": "Чтение с экрана",
        "Sleep": "Сон",
        "Restart": "Перезагрузка",
        "Shut Down": "Выключить",
        "Confirm": "Подтвердить",
        "Authentication failed": "Ошибка входа",
        "Enter a username": "Введите имя пользователя",
        "ddd MMM d": "ddd, d MMM",
        "dddd, MMMM d": "dddd, d MMMM"
    }
};

function code() {
    if (Qt.uiLanguage) return Qt.uiLanguage;
    return String(Qt.locale().name || "en").split("_")[0];
}

function tr(text) {
    if (typeof text !== "string") return text;
    var table = translations[code()];
    return table && Object.prototype.hasOwnProperty.call(table, text) ? table[text] : text;
}

function locale() {
    return Qt.uiLanguage ? Qt.locale(Qt.uiLanguage) : Qt.locale();
}
