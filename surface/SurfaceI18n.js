.pragma library

var translations = {
    ru: {
        " more notification": "ещё %1 уведомление",
        " more notifications": "ещё %1 уведомлений",
        " more notifications (2-4)": "ещё %1 уведомления",
        " · Paused": " · Пауза",
        "Accessibility": "Специальные возможности",
        "Alarm": "Будильник",
        "Authentication failed": "Ошибка входа",
        "Caps Lock is on": "Включён Caps Lock",
        "Confirm": "Подтвердить",
        "Done": "Готово",
        "Enter Password": "Введите пароль",
        "Enter a username": "Введите имя пользователя",
        "Enter your password to unlock": "Введите пароль для разблокировки",
        "High Contrast": "Высокий контраст",
        "Keyboard Layout": "Раскладка клавиатуры",
        "Large Text": "Крупный текст",
        "Magnifier": "Лупа",
        "More Layouts": "Другие раскладки",
        "Notification": "Уведомление",
        "Off": "Выкл",
        "On-Screen Keyboard": "Экранная клавиатура",
        "Other…": "Другой…",
        "Reduce Motion": "Уменьшить движение",
        "Restart": "Перезагрузка",
        "Screen Reader": "Чтение с экрана",
        "Session": "Сеанс",
        "Shut Down": "Выключить",
        "Sleep": "Сон",
        "Snooze": "Отложить",
        "Stop": "Стоп",
        "Stopwatch": "Секундомер",
        "Timer": "Таймер",
        "Username": "Имя пользователя",
        "Your password is required to log in": "Для входа требуется пароль",
        "ddd MMM d": "ddd, d MMM",
        "dddd, MMMM d": "dddd, d MMMM",
        "m ago": " мин назад",
        "now": "сейчас"
    },
    es: {
    }
};

function code() {
    if (Qt.uiLanguage) return Qt.uiLanguage;
    return String(Qt.locale().name || "en").split("_")[0];
}

function tr(text) {
    if (typeof text !== "string") return text;
    var lang = code();
    if (!Object.prototype.hasOwnProperty.call(translations, lang)) return text;
    var table = translations[lang];
    return table && Object.prototype.hasOwnProperty.call(table, text) ? table[text] : text;
}

function countKey(language, n) {
    if (language === "ru") {
        var abs = Math.abs(n);
        var mod100 = abs % 100;
        var mod10 = abs % 10;
        if (mod100 >= 11 && mod100 <= 14) return " more notifications";
        if (mod10 === 1) return " more notification";
        if (mod10 >= 2 && mod10 <= 4) return " more notifications (2-4)";
        return " more notifications";
    }
    return n === 1 ? " more notification" : " more notifications";
}

function moreNotifications(n) {
    var translated = tr(countKey(code(), n));
    return translated.indexOf("%1") !== -1 ? translated.replace("%1", n) : n + translated;
}

function locale() {
    return Qt.uiLanguage ? Qt.locale(Qt.uiLanguage) : Qt.locale();
}
