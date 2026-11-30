-- WhatTheWhisper -- Русский.
--
-- `true` означает «так же, как по-английски», и это написано намеренно: имя
-- продукта или название формата не переводят, а сказать об этом здесь -- разница
-- между «мы так решили» и «кто-то забыл строку».

local _, ns = ...

ns.RegisterLocale("ruRU", {
	-- Окно
	["WhatTheWhisper"] = true,
	["Conversations"] = "Разговоры",
	["Search conversations"] = "Поиск по разговорам",
	["Search messages"] = "Поиск по сообщениям",
	["Character details"] = "Сведения о персонаже",
	["Class, level, guild, zone and realm under the header."] =
		"Класс, уровень, гильдия, зона и игровой мир под заголовком.",
	["Class"] = "Класс",
	["Race"] = "Раса",
	["Guild"] = "Гильдия",
	["Zone"] = "Зона",
	["Realm"] = "Игровой мир",
	["BattleTag"] = true,
	["Character"] = "Персонаж",
	["not known"] = "неизвестно",
	["New conversation"] = "Новый разговор",
	["Settings"] = "Настройки",
	["All windows"] = "Все окна",
	["Show every open conversation window side by side."] =
		"Показывает все открытые окна разговоров рядом друг с другом.",
	["Click a window to go to it, or press Escape"] =
		"Щёлкните по окну, чтобы перейти к нему, или нажмите Esc",
	["Minimize"] = "Свернуть",
	["Close"] = "Закрыть",
	["Maximize"] = "Развернуть",
	["Restore"] = "Восстановить",
	["Pop out"] = "Отделить",
	["Dock"] = "Присоединить",
	["Pin"] = "Закрепить",
	["Unpin"] = "Открепить",
	["Back"] = "Назад",

	-- Написание сообщения
	["Message %s..."] = "Сообщение для %s...",
	["Type a message..."] = "Напишите сообщение...",
	["Send"] = "Отправить",
	["Emoji"] = "Эмодзи",
	["%d characters over the limit"] = "Лишних символов: %d",
	["Will be sent as %d messages"] = "Будет отправлено %d сообщениями",

	-- Состояние разговоров
	["Today"] = "Сегодня",
	["Yesterday"] = "Вчера",
	["Online"] = "В сети",
	["Offline"] = "Не в сети",
	["Away"] = "Отошёл",
	["Busy"] = "Занят",
	["Muted"] = "Без звука",
	["Pinned"] = "Закреплён",
	["You"] = "Вы",
	["Delivered"] = "Доставлено",
	["Sending"] = "Отправляется",
	["Not delivered"] = "Не доставлено",
	["%s is not online"] = "%s не в сети",
	["There is no character named %s."] = "Персонажа с именем %s не существует.",
	["Character names are 2 to 12 letters, with no spaces, numbers or punctuation."] =
		"Имя персонажа -- от 2 до 12 букв, без пробелов, цифр и знаков препинания.",
	["That realm name is not valid."] = "Такое название игрового мира недопустимо.",
	["A BattleTag looks like Name#1234."] = "BattleTag выглядит так: Имя#1234.",
	["%d new messages"] = "Новых сообщений: %d",
	["1 new message"] = "1 новое сообщение",
	["Level %d"] = "Уровень %d",
	["Battle.net"] = true,

	-- Пустые состояния
	["No conversations yet"] = "Разговоров пока нет",
	["Whisper someone to start a conversation."] =
		"Шепните кому-нибудь, чтобы начать разговор.",
	["Pick a conversation"] = "Выберите разговор",
	["Your whispers are kept here, one thread per player."] =
		"Ваш шёпот хранится здесь, по одной ветке на игрока.",
	["No matches"] = "Ничего не найдено",
	["Try a different name or word."] = "Попробуйте другое имя или слово.",
	["Start the conversation"] = "Начните разговор",
	["Say hi to %s."] = "Поздоровайтесь с %s.",
	["History is off"] = "История выключена",
	["Enable it in Settings > History to keep messages."] =
		"Включите её в «Настройки > История», чтобы сообщения сохранялись.",
	["Nothing to show"] = "Показывать нечего",

	-- Контекстное меню
	["Whisper"] = "Шепнуть",
	["Invite to group"] = "Пригласить в группу",
	["Add friend"] = "Добавить в друзья",
	["Ignore"] = "Игнорировать",
	["Copy name"] = "Копировать имя",
	["Copy message"] = "Копировать сообщение",
	["Copy conversation"] = "Копировать разговор",
	["Export conversation"] = "Экспортировать разговор",
	["Clear history"] = "Очистить историю",
	["Mute conversation"] = "Отключить звук разговора",
	["Unmute conversation"] = "Включить звук разговора",
	["Pin conversation"] = "Закрепить разговор",
	["Unpin conversation"] = "Открепить разговор",
	["Close conversation"] = "Закрыть разговор",
	["Look up"] = "Запросить",
	["Mark as read"] = "Отметить прочитанным",
	["Mark as unread"] = "Отметить непрочитанным",
	["Copy URL"] = "Копировать ссылку",
	["Open in copy box"] = "Открыть в окне копирования",

	-- Диалоги
	["Copy"] = "Копировать",
	["Press Ctrl+C to copy, then Esc to close."] =
		"Нажмите Ctrl+C, чтобы скопировать, затем Esc, чтобы закрыть.",
	["Press Ctrl+C to copy, or save it to a file."] =
		"Нажмите Ctrl+C, чтобы скопировать, или сохраните в файл.",
	["Save to file"] = "Сохранить в файл",
	["Saved. It is in %s after your next reload or logout."] =
		"Сохранено. Файл появится в %s после перезагрузки интерфейса или выхода.",
	["That conversation is too large to save."] =
		"Этот разговор слишком велик, чтобы его сохранить.",
	["There was nothing to save."] = "Сохранять было нечего.",
	["Export"] = "Экспорт",
	["Plain text"] = "Обычный текст",
	["BBCode"] = true,
	["Markdown"] = true,
	["CSV"] = true,
	["Clear this conversation?"] = "Очистить этот разговор?",
	["Clear all history?"] = "Очистить всю историю?",
	["This removes %d stored messages. It cannot be undone."] =
		"Будет удалено сохранённых сообщений: %d. Отменить это нельзя.",
	["This removes every stored message in %d conversations. It cannot be undone."] =
		"Будут удалены все сохранённые сообщения в %d разговорах. Отменить это нельзя.",
	["Cancel"] = "Отмена",
	["Confirm"] = "Подтвердить",
	["Delete"] = "Удалить",
	["That kind of link only opens from the game's own chat window."] = "Ссылки такого типа открываются только в окне чата игры.",
	["Size"] = "Размер",
	["Interface scale"] = "Масштаб интерфейса",
	["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."] = "Увеличивает или уменьшает все окна аддона вместе с текстом. Чтобы изменить только одно окно, потяните за его угол.",
	["Automatic (Manrope)"] = "Автоматически (Manrope)",
	["Quick replies"] = "Быстрые ответы",
	["On my way"] = "Уже иду",
	["One moment, please"] = "Минутку, пожалуйста",
	["Thank you!"] = "Спасибо!",
	["Sorry, I am busy right now"] = "Извини, я сейчас занят",
	["Edit quick replies..."] = "Изменить быстрые ответы...",
	["Lines you send often. Choosing one puts it in the message box, ready to change. Leave a field empty to not use it."] = "Фразы, которые вы часто отправляете. Выбранная фраза попадает в поле сообщения, и её можно изменить. Пустое поле не используется.",
	["Restore the starters"] = "Вернуть стандартные",
	["Lines you send often, one click away in the message box."] = "Часто отправляемые фразы, в один клик в поле сообщения.",
	["Edit"] = "Изменить",
	["Delete conversation"] = "Удалить беседу",
	["Delete this conversation?"] = "Удалить эту беседу?",
	["This removes the conversation with %s and its %d stored messages. It cannot be undone."] = "Будут удалены беседа с %s и её сохранённые сообщения (%d). Это нельзя отменить.",
	["Delete all conversations"] = "Удалить все беседы",
	["Delete all conversations?"] = "Удалить все беседы?",
	["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."] = "Будут удалены все беседы (%d) и все сохранённые сообщения. Прозвища сохранятся. Это нельзя отменить.",

	-- Разделы настроек
	["General"] = "Общие",
	["Appearance"] = "Внешний вид",
	["Messages"] = "Сообщения",
	["History"] = "История",
	["Sounds"] = "Звуки",
	["Notifications"] = "Уведомления",
	["Animations"] = "Анимация",
	["Tabs"] = "Вкладки",
	["Windows"] = "Окна",
	["Combat"] = "Бой",
	["Links"] = "Ссылки",
	["Emoticons"] = "Смайлики",
	["Advanced"] = "Дополнительно",
	["Search settings"] = "Поиск по настройкам",
	["No settings match your search"] = "Ни одна настройка не подходит под запрос",
	["Try a shorter word, or clear the search."] =
		"Попробуйте слово покороче или очистите поиск.",
	["Nothing here yet"] = "Здесь пока пусто",

	-- Настройки: общие
	["Enable WhatTheWhisper"] = "Включить WhatTheWhisper",
	["Route whispers into the messenger instead of the default chat frame."] =
		"Направляет шёпот в мессенджер вместо обычного окна чата.",
	["Open on new whisper"] = "Открывать при новом шёпоте",
	["Show the messenger automatically when someone whispers you."] =
		"Показывает мессенджер сам, когда вам кто-то шепчет.",
	["Auto-switch to new conversations"] = "Самому переключаться на новые разговоры",
		"Уход от того, что вы читаете, по умолчанию выключен.",
	["Minimap button"] = "Кнопка у миникарты",
	["Show a button on the minimap to toggle the messenger."] =
		"Показывает у миникарты кнопку, открывающую и закрывающую мессенджер.",
	["Keep messenger open in combat"] = "Не закрывать мессенджер в бою",

	-- Настройки: внешний вид
	["Skin"] = "Оформление",
	["Font"] = "Шрифт",
	["Font size"] = "Размер шрифта",
	["Background opacity"] = "Непрозрачность фона",
	["Corner radius"] = "Скругление углов",
	["Density"] = "Плотность",
	["Comfortable"] = "Свободная",
	["Compact"] = "Плотная",
	["Sidebar width"] = "Ширина боковой панели",
	["Use class colours"] = "Цвета классов",
	["Show timestamps"] = "Показывать время",
	["24 hour"] = "24 часа",
	["12 hour"] = "12 часов",
	["Show avatars"] = "Показывать аватары",
	["Avatar style"] = "Вид аватара",
	["Automatic"] = "Автоматически",
	["The game's chat font"] = "Шрифт чата игры",
	["Class icon"] = "Значок класса",
	["Initials"] = "Инициалы",
	["Chat bubbles"] = "Облачка сообщений",
	["Group messages"] = "Группировать сообщения",
	["Collapse consecutive messages from the same player."] =
		"Объединяет идущие подряд сообщения одного игрока.",
	["Show date separators"] = "Показывать разделители по датам",
	["Bubble opacity"] = "Непрозрачность облачек",
	["Message spacing"] = "Расстояние между сообщениями",

	-- Настройки: расположение
	["Layout"] = "Расположение",
	["Sidebar"] = "Боковая панель",
	["Tabbed"] = "Вкладками",
	["Hybrid"] = "Смешанное",
	["Close tabs after"] = "Закрывать вкладки через",
	["Never"] = "Никогда",
	["%d minutes"] = "%d мин.",
	["Blink unread tabs"] = "Мигание непрочитанных вкладок",
	["Open a tab for every conversation"] = "Открывать вкладку для каждого разговора",
	["Snap windows together"] = "Прилипание окон друг к другу",
	["Lock window position"] = "Закрепить положение окна",
	["Remember window positions"] = "Запоминать положение окон",

	-- Настройки: история
	["Keep history"] = "Хранить историю",
	["Disabled"] = "Выключено",
	["This session"] = "Этот сеанс",
	["1 day"] = "1 день",
	["7 days"] = "7 дней",
	["30 days"] = "30 дней",
	["Unlimited"] = "Без ограничения",
	["Max messages per conversation"] = "Макс. сообщений в разговоре",
	["Max conversations"] = "Макс. разговоров",
	["Stored messages: %d in %d conversations"] =
		"Сохранено сообщений: %d в %d разговорах",
	["Estimated size: %s"] = "Примерный объём: %s",
	["Clear all history"] = "Очистить всю историю",

	-- Настройки: звуки
	["Sound for friends and guild"] = "Звук для друзей и гильдии",
	["Same as other whispers"] = "Как у остальных шепотов",
	["Friends, guildmates and Battle.net friends."] = "Друзья, согильдийцы и друзья Battle.net.",
	["%d unread"] = "Непрочитанных: %d",
	["No new messages"] = "Новых сообщений нет",
	["Repeat sound cooldown"] = "Пауза между повторами звука",
	["%d seconds"] = "%d сек.",
	["Do not disturb"] = "Не беспокоить",
	["Silence everything until you turn this off."] =
		"Полная тишина, пока вы это не выключите.",
	["Mute in combat"] = "Без звука в бою",
	["Mute in dungeons"] = "Без звука в подземельях",
	["Mute in raids"] = "Без звука в рейдах",
	["Mute in arenas"] = "Без звука на аренах",
	["Mute in battlegrounds"] = "Без звука на полях боя",
	["None"] = "Нет",
	["Custom file"] = "Свой файл",

	-- Настройки: уведомления
	["Show toast notifications"] = "Показывать всплывающие уведомления",
	["Toast position"] = "Положение уведомлений",
	["Not spam"] = "Не спам",
	["Mark as spam"] = "Отметить как спам",
	["Filtered"] = "Отфильтровано",
	["Spam filter"] = "Фильтр спама",
	["Filter whispers containing"] = "Фильтровать шепот со словами",
	["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] = "Слова или фразы через запятую. Фильтруются только незнакомцы — никогда друзья, согильдийцы и те, кому вы писали. Отфильтрованный шепот сохраняется, без уведомлений, внизу списка.",
	["Also in dungeons, raids and PvP"] = "Также в подземельях, рейдах и PvP",
	["Off: inside an instance a whisper only shows a card and plays its sound."] = "Выключено: в подземелье шепот только показывает уведомление и играет звук.",
	["Invite to guild"] = "Пригласить в гильдию",
	["Hello! This is a test."] = "Привет! Это тест.",
	["Drag to move"] = "Перетащите",
	["Right-click when done."] = "Правый щелчок — готово.",
	["Click to show"] = "Нажмите, чтобы показать",
	["Report"] = "Пожаловаться",
	["Only whispers from this session can be reported."] = "Пожаловаться можно только на шепот из этого сеанса.",
	["Right-click %s, then choose Report in the menu."] = "Щелкните правой кнопкой по %s и выберите в меню «Пожаловаться».",
	["Where you put it"] = "Там, куда вы поставили",
	["Move notifications"] = "Переместить уведомления",
	["Drag the sample anywhere on the screen. Right-click it when done."] = "Перетащите образец в любое место экрана. Правый щелчок — готово.",
	["Move"] = "Переместить",
	["Notification size"] = "Размер уведомлений",
	["Show a test notification"] = "Показать тестовое уведомление",
	["Test"] = "Проверить",
	["Top right"] = "Сверху справа",
	["Top left"] = "Сверху слева",
	["Bottom right"] = "Снизу справа",
	["Bottom left"] = "Снизу слева",
	["Toast duration"] = "Длительность уведомлений",
	["Flash taskbar icon"] = "Мигать значком на панели задач",
	["Show unread badge"] = "Показывать счётчик непрочитанных",
	["Summarise repeated messages"] = "Сворачивать повторяющиеся сообщения",

	-- Настройки: анимация
	["Animation level"] = "Уровень анимации",
	["Off"] = "Выключена",
	["Reduced"] = "Пониженная",
	["Normal"] = "Обычная",
	["Fancy"] = "Богатая",
	["Smooth scrolling"] = "Плавная прокрутка",

	-- Настройки: бой
	["Entering combat"] = "При входе в бой",
	["Do nothing"] = "Ничего не делать",
	["Fade conversations"] = "Приглушать разговоры",
	["Minimize conversations"] = "Сворачивать разговоры",
	["Hide conversations"] = "Скрывать разговоры",
	["Leaving combat"] = "При выходе из боя",
	["Restore previous state"] = "Вернуть как было",
	["Stay hidden"] = "Оставить скрытым",
	["Combat fade opacity"] = "Непрозрачность в бою",

	-- Настройки: ссылки и смайлики
	["Detect links"] = "Распознавать ссылки",
	["Highlight links in messages and make them clickable."] =
		"Подсвечивает ссылки в сообщениях и делает их нажимаемыми.",
	["Link colour"] = "Цвет ссылок",
	["Emoticon style"] = "Вид смайликов",
	["Text"] = "Текст",
	["Coloured text"] = "Цветной текст",
	["Images"] = "Картинки",
	["Convert raid target markers"] = "Заменять рейдовые метки значками",

	-- Настройки: дополнительно
	["Debug messages"] = "Отладочные сообщения",
	["Reset everything"] = "Сбросить всё",
	["Profile"] = "Профиль",
	["Diagnostics"] = "Диагностика",
	["Client"] = "Клиент",
	["Reset window positions"] = "Сбросить положение окон",

	-- Выбор эмодзи
	["Smileys"] = "Смайлики",
	["Symbols"] = "Символы",
	["Markers"] = "Метки",
	["Recent"] = "Недавние",

	-- Уведомления
	["%s is offline. Message not delivered."] =
		"%s не в сети. Сообщение не доставлено.",
	["Message too long, sent as %d parts."] =
		"Сообщение слишком длинное, отправлено %d частями.",

	-- Справка по командам
	["Commands:"] = "Команды:",
	["/wtw - toggle the messenger"] = "/wtw -- открыть или закрыть мессенджер",
	["Right-click for the list"] = "Правый щелчок -- список",
	["Mark all as read"] = "Отметить всё прочитанным",
	["Hide minimap button"] = "Скрыть кнопку у миникарты",
	["/wtw config - open settings"] = "/wtw config -- открыть настройки",
	["/wtw <name> - open a conversation"] = "/wtw <имя> -- открыть разговор",
	["/wtw clear - clear all history"] = "/wtw clear -- очистить всю историю",
	["/wtw diag - print client diagnostics"] =
		"/wtw diag -- вывести диагностику клиента",

	-- Подписи, добавленные вместе со схемой настроек
	["Drop shadows"] = "Тени",
	["Square"] = "Прямые",
	["Round"] = "Скруглённые",
	["Always"] = "Всегда",
	["Timestamp on hover"] = "Время при наведении",
	["Maximum toasts"] = "Макс. уведомлений сразу",
	["Show delivery state"] = "Показывать состояние доставки",
	["Show whether the server accepted each message you send."] =
		"Показывает, принял ли сервер каждое отправленное вами сообщение.",
	["Mark read when focused"] = "Считать прочитанным при переходе в окно",
	["Reset all settings?"] = "Сбросить все настройки?",
	["Every option goes back to its default. Message history is not touched."] =
		"Каждая настройка вернётся к исходному значению. История сообщений не затрагивается.",
	["Reset"] = "Сбросить",
	["Enter a character name"] = "Введите имя персонажа",
	["Name"] = "Имя",
	["Open"] = "Открыть",
	["Whisper a player"] = "Шепнуть игроку",
	["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."] =
		"Что-то несколько раз пошло не так, поэтому шёпот снова выводится в окне чата. Подробности -- /wtw debug.",
	["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."] =
		"Здесь аддоны не могут прочитать шёпот, поэтому он показывается в окне чата.",
	["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."] =
		"Здесь аддоны пока не могут прочитать шёпот. Он в окне чата и появится здесь, когда вы выйдете.",
	["Whispers cannot be sent from here. Use the game's own chat box."] =
		"Отсюда шёпот отправить нельзя. Воспользуйтесь обычной строкой чата.",
	["Keep whispers in the chat frame"] =
		"Оставить шёпот в окне чата",
	["Show hidden message"] =
		"Показать скрытое сообщение",
	["Save"] =
		"Сохранить",
	["Shown instead of their name, here only"] =
		"Показывается вместо имени, только здесь",
	["Nickname"] =
		"Прозвище",
	["Remove nickname"] =
		"Убрать прозвище",
	["Change nickname"] =
		"Изменить прозвище",
	["Add a nickname"] =
		"Задать прозвище",
	["Message hidden by the game's chat filter."] =
		"Сообщение скрыто чат-фильтром игры.",
	["Your game gives every whisper its own chat tab, beside this window."] =
		"Ваша игра даёт каждому шёпоту отдельную вкладку чата, рядом с этим окном.",
	["The game opens its own whisper windows"] =
		"Игра открывает собственные окна для шёпота",
	["Debug logging on."] = "Отладочный журнал включён.",
	["Debug logging off."] = "Отладочный журнал выключен.",
	["/wtw show / hide - open or close the messenger"] =
		"/wtw show / hide -- открыть или закрыть мессенджер",
	["/wtw debug - toggle developer logging"] =
		"/wtw debug -- включить или выключить журнал разработчика",
	["/wtw reset - restore default settings"] =
		"/wtw reset -- вернуть исходные настройки",
	["WhatTheWhisper is ready. Type /wtw to open it."] =
		"WhatTheWhisper готов. Введите /wtw, чтобы открыть его.",
	["Theme"] = "Тема",
	["Language"] = "Язык",
	["Independent of the game's own language."] = "Не зависит от языка самой игры.",
	["Languages this game client has no font for are not listed."] =
		"Языки, для которых в этом клиенте нет шрифта, в списке не показаны.",
	["Typography"] = "Шрифты",
	["Show chat bubbles"] = "Показывать облачка сообщений",
	["Mode"] = "Режим",
	["Nothing logged yet."] = "В журнале пока пусто.",
	["/wtw debug log - show the last few entries"] =
		"/wtw debug log -- показать последние записи",
	["Open when you start a whisper"] = "Открывать, когда вы начинаете шёпот",
	["Typing /w in the default chat box opens that conversation here."] =
		"Набранное /w в обычной строке чата открывает этот разговор здесь.",
	["A character here has a first and a second name, both letters only."] = "Здесь у персонажа есть имя и фамилия, и то и другое только из букв.",
	["There are no public profile sites for this version of the game yet."] = "Для этой версии игры пока нет публичных сайтов с профилями.",
	["The profile sites do not cover this region."] = "Сайты с профилями не охватывают этот регион.",
	["This realm's name cannot be turned into a web address here."] = "Название этого мира нельзя превратить здесь в веб-адрес.",
	["Click an address, then press Ctrl+C to copy it."] = "Нажмите на адрес, затем Ctrl+C, чтобы скопировать его.",
	["Remove friend"] = "Удалить из друзей",
	["Unignore"] = "Перестать игнорировать",
	["Show whispers"] = "Показывать шепот",
	["Messenger only"] = "Только в мессенджере",
	["Messenger and chat"] = "Мессенджер и чат",
	["For whispers you receive and whispers you send. Nothing is lost either way."] = "Для полученного и отправленного шепота. Ничего не теряется в любом случае.",
	["New whispers open"] = "Новый шепот открывается",
	["In the messenger"] = "В мессенджере",
	["In their own window"] = "В отдельном окне",
	["Sent"] = "Отправлено",
	["Send again"] = "Отправить снова",
	["aka"] = "он же",
	["Could not add %s as a friend. Type /friend %s in the chat box instead."] =
		"Не удалось добавить %s в друзья. Введите в чат /friend %s.",
	["%s is offline, or no character has that name."] = "%s не в сети, или персонажа с таким именем нет.",
	["More"] = "Ещё",
	["Next match"] = "Следующее совпадение",
	["Previous match"] = "Предыдущее совпадение",
	["Also close the game's whisper tab"] = "Закрывать и вкладку шёпота в игре",
	["Closing a conversation here also closes the game's own chat tab for that person."] =
		"Если закрыть беседу здесь, закроется и игровая вкладка чата для этого человека.",
	["Opening the messenger"] = "Открытие мессенджера",
	["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."] =
		"Когда мессенджер открыт, новый шёпот переключает на свою беседу. Выкл.: он ждёт в списке.",
	["Names"] = "Имена",
	["Automatic: only for players from another realm."] = "Автоматически: только для игроков с другого сервера.",
	["Whispers"] = "Шёпот",
	["Conversation list"] = "Список бесед",
	["How tall each row in the list is."] = "Высота каждой строки в списке.",
	["Time and date"] = "Время и дата",
	["Pointing at a message still shows when it was sent."] =
		"При наведении на сообщение всё равно видно, когда оно отправлено.",
	["Clock"] = "Часы",
	["Date format"] = "Формат даты",
	["For the date lines in a conversation and older entries in the list."] =
		"Для строк с датой в беседе и старых записей в списке.",
	["Read and delivered"] = "Прочитано и доставлено",
	["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."] =
		"Открытая беседа считается прочитанной. Выкл.: она остаётся непрочитанной, пока вы не отметите её сами.",
	["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."] =
		"Боковая панель: все беседы в одном списке. Вкладки: по вкладке на каждую открытую беседу. Смешанное: и то и другое.",
	["Off: only conversations you open yourself get a tab."] =
		"Выкл.: вкладку получают только беседы, которые вы открыли сами.",
	["Read tabs nobody has written in for that long. Pinned ones stay."] =
		"Прочитанные вкладки, в которых так долго никто не писал. Закреплённые остаются.",
	["Conversation windows dragged close to another window line up with it."] =
		"Окна бесед, подтянутые к другому окну, выравниваются по нему.",
	["Where the messenger was and how large, kept across logins."] =
		"Где был мессенджер и какого размера — сохраняется между входами в игру.",
	["Past this, the oldest messages go first."] = "Сверх этого первыми удаляются самые старые сообщения.",
	["Past this, the conversations quiet the longest go first. Pinned ones are kept."] =
		"Сверх этого первыми удаляются беседы, молчащие дольше всех. Закреплённые сохраняются.",
	["Sound while the messenger is closed"] = "Звук, когда мессенджер закрыт",
	["Sound while the messenger is open"] = "Звук, когда мессенджер открыт",
	["For a whisper in a conversation you are not looking at."] =
		"Для шёпота в беседе, на которую вы сейчас не смотрите.",
	["Sound when someone says your name"] = "Звук, когда кто-то называет ваше имя",
	["Comes before all the others, in group chats and channels too."] =
		"Важнее всех остальных, в том числе в групповых чатах и каналах.",
	["Sound when a conversation window opens"] = "Звук при открытии окна беседы",
	["One sound per conversation in this time, however many messages arrive."] =
		"Один звук на беседу за это время, сколько бы сообщений ни пришло.",
	["Custom sound file"] = "Свой звуковой файл",
	["Played by every sound set to Custom file. For example:"] =
		"Используется каждым звуком со значением «Свой файл». Например:",
	["A small card for a whisper you cannot see right now."] =
		"Небольшая карточка для шёпота, которого вы сейчас не видите.",
	["A card that stands for several messages says how many, as in (3)."] =
		"Карточка для нескольких сообщений показывает их число, например (3).",
	["Elsewhere"] = "Прочее",
	["The unread count on the minimap button."] = "Число непрочитанных на кнопке у миникарты.",
	["When a whisper arrives while the game is in the background."] = "Когда шёпот приходит, пока игра в фоне.",
	["Open when you send a whisper"] = "Открывать при отправке шёпота",
	["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."] =
		"Шёпот, отправленный из обычного чата, макроса или другого аддона, открывает здесь свою беседу. Выкл.: он всё равно сохраняется в истории.",
	["Window layer"] = "Слой окна",
	["Above the game's windows"] = "Поверх окон игры",
	["Level with the game's windows"] = "На одном уровне с окнами игры",
	["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."] =
		"На одном уровне сумка или окно персонажа, открытые позже, закрывают мессенджер, пока вы по нему не щёлкнете.",
	["Choose a picture..."] = "Выбрать изображение…",
	["Change picture..."] = "Сменить изображение…",
	["Remove picture"] = "Убрать изображение",
	["Choose a picture"] = "Выбор изображения",
	["For %s. Only you see it."] = "Для %s. Видите только вы.",
	["This client has no icons to choose from."] = "В этом клиенте нет значков для выбора.",
	["Use the default picture"] = "Стандартное изображение",
	["Group chats and channels"] = "Групповые чаты и каналы",
	["With other WhatTheWhisper users"] = "С другими пользователями WhatTheWhisper",
	["Stop zone alerts"] = "Не сообщать о смене зоны",
	["Tell me when they change zone"] = "Сообщать о смене зоны",
	["%s is now in %s."] = "%s теперь в зоне %s.",
	["Has WhatTheWhisper"] = "Есть WhatTheWhisper",
	["Message request"] = "Запрос на переписку",
	["Accept"] = "Принять",
	["Whisper %s"] = "Шепнуть %s",
	["Block %s..."] = "Заблокировать %s…",
	["Channel spam"] = "Спам в каналах",
	["Hide channel spam"] = "Скрывать спам в каналах",
	["In the messenger and the game's chat"] = "В мессенджере и в игровом чате",
	["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."] =
		"Только Торговля, Общий и другие каналы. Шёпот, чаты гильдии, группы и рейда не затрагиваются, а в эпохальных+, боях с боссами и PvP из игрового чата ничего не скрывается.",
	["Sales and boosting"] = "Продажи и бусты",
	["Boosts, carries, gold and cheap services."] = "Бусты, кэрри, золото и дешёвые услуги.",
	["Guild recruitment"] = "Набор в гильдии",
	["Guilds and communities looking for members."] = "Гильдии и сообщества, которые ищут участников.",
	["WTS, WTB and LFW"] = "WTS, WTB и LFW",
	["Every buy and sell line. Trade chat is mostly these, so this one is off by default."] =
		"Каждая строка о покупке и продаже. Торговый чат почти весь из них, поэтому по умолчанию выключено.",
	["Link spam"] = "Спам ссылками",
	["Lines made of four or more links, and the joke links that go round."] =
		"Строки из четырёх и более ссылок и известные шуточные ссылки.",
	["Also hide channel lines containing"] = "Также скрывать строки каналов, содержащие",
	["Words or phrases, separated by commas."] = "Слова или фразы через запятую.",
	["Group chats"] = "Групповые чаты",
	["Channels"] = "Каналы",
	["Channel"] = "Канал",
	["Group chat"] = "Групповой чат",
	["Party"] = "Группа",
	["Raid"] = "Рейд",
	["Instance"] = "Подземелье",
	["Officer"] = "Офицеры",
	["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."] =
		"Чаты группы, рейда, подземелья, гильдии и офицеров как отдельные беседы. Они остаются и в игровом чате и звучат, только когда кто-то называет ваше имя.",
	["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."] =
		"Торговля, Общий, ПоискСпутников и ваши собственные каналы как беседы. Непрочитанными считаются, только когда кто-то называет ваше имя.",
	["typing..."] = "печатает…",
	["Seen"] = "Просмотрено",
	["React"] = "Реакция",
	["Remove reaction"] = "Убрать реакцию",
	["Okay"] = "Окей",
	["Love"] = "Люблю",
	["Haha"] = "Ха-ха",
	["Wow"] = "Ого",
	["Sad"] = "Грустно",
	["Fire"] = "Огонь",
	["Talk to WhatTheWhisper on the other end"] = "Общаться с WhatTheWhisper на другой стороне",
	["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."] =
		"Реакции, «печатает» и «Просмотрено» с теми, у кого тоже есть этот аддон. Больше никому не отправляется.",
	["Typing indicator"] = "Индикатор набора",
	["Show when they are typing, and let them see when you are."] =
		"Показывать, когда они печатают, и показывать им, когда печатаете вы.",
	["Read receipts"] = "Отчёты о прочтении",
	["Show Seen under your message, and let them see when you have read theirs."] =
		"Показывать «Просмотрено» под вашим сообщением и показывать им, когда вы прочитали их сообщения.",
	["Reply"] = "Ответить",
	["Cancel reply"] = "Отменить ответ",
	["Requests"] = "Запросы",
	["Request"] = "Запрос",
	["Accept request"] = "Принять запрос",
	["Blocked"] = "Заблокирован",
	["Unblock"] = "Разблокировать",
	["Block..."] = "Заблокировать…",
	["Block for a day"] = "Заблокировать на день",
	["Block for a week"] = "Заблокировать на неделю",
	["Block for good"] = "Заблокировать навсегда",
	["Message requests"] = "Запросы на переписку",
	["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."] =
		"Первый шёпот от незнакомца молча ждёт в «Запросах», пока вы не примете его или не ответите. Друзей, согильдийцев и друзей Battle.net это не касается.",
	["Blocked players"] = "Заблокированные игроки",
	["Unblock everyone"] = "Разблокировать всех",
	["Stop online alerts"] = "Не сообщать о входе в сеть",
	["Tell me when they come online"] = "Сообщать, когда в сети",
	["%s is now online."] = "%s теперь в сети.",
	["Zone in the list"] = "Зона в списке",
	["Where friends and guildmates are, beside their name."] =
		"Где сейчас друзья и согильдийцы — рядом с их именем.",
	["Note"] = "Заметка",
	["Add a note"] = "Добавить заметку",
	["Edit note"] = "Изменить заметку",
	["Remove note"] = "Удалить заметку",
	["Only you can see this"] = "Это видите только вы",
	["Attach to the minimap"] = "Прикрепить к миникарте",
	["Place anywhere on screen"] = "Разместить в любом месте экрана",
	["Button position"] = "Положение кнопки",
	["On the minimap"] = "У миникарты",
	["Anywhere on screen"] = "В любом месте экрана",
	["Drag the button to move it. Off the minimap it can go anywhere."] =
		"Перетащите кнопку, чтобы переместить её. Отделённая от миникарты, она может стоять где угодно.",
	["WhatTheWhisper is still loading. Try again in a moment."] =
		"WhatTheWhisper ещё загружается. Попробуйте чуть позже.",
	["Done"] = "Готово",
	["Select several"] = "Выбрать несколько",
	["Select all"] = "Выбрать все",
	["Select none"] = "Снять выбор",
	["Delete (%d)"] = "Удалить (%d)",
	["Delete %d conversations?"] = "Удалить беседы (%d)?",
	["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."] =
		"Будут удалены беседы (%d) и сохранённые в них сообщения (%d). Прозвища останутся. Отменить нельзя.",
	["Jump to latest"] = "К последним",
	["New messages"] = "Новые сообщения",
	["Save as quick reply"] = "Сохранить как быстрый ответ",
	["Saved as a quick reply."] = "Сохранено как быстрый ответ.",
	["That is already one of your quick replies."] = "Это уже один из ваших быстрых ответов.",
	["Your quick replies are full. Remove one first."] = "Быстрых ответов уже максимум. Сначала удалите один.",
	["Delete message"] = "Удалить сообщение",
	["The message is removed from your history. It is not removed for %s."] =
		"Сообщение удаляется из вашей истории. У %s оно останется.",
	["Nicknames"] = "Прозвища",
	["After the name"] = "После имени",
	["Before the name"] = "Перед именем",
	["Instead of the name"] = "Вместо имени",
	["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."] =
		"Как список и заголовок беседы показывают прозвище, которое вы дали. При «Вместо имени» наведение на изображение в заголовке всё равно показывает, кто это.",
	["Battle.net friend"] = "Друг по Battle.net",
})
