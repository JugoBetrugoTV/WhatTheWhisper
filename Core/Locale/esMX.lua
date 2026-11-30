-- WhatTheWhisper -- Español (Latinoamérica).
--
-- `true` significa "igual que en inglés", escrito a propósito: el nombre de un
-- producto o de un formato no se traduce, y decirlo aquí es la diferencia entre
-- "lo hemos decidido" y "a alguien se le olvidó la línea".

local _, ns = ...

ns.RegisterLocale("esMX", {
	-- Ventana
	["WhatTheWhisper"] = true,
	["Conversations"] = "Conversaciones",
	["Search conversations"] = "Buscar conversaciones",
	["Search messages"] = "Buscar mensajes",
	["Character details"] = "Detalles del personaje",
	["Class, level, guild, zone and realm under the header."] =
		"Clase, nivel, hermandad, zona y reino bajo la cabecera.",
	["Class"] = "Clase",
	["Race"] = "Raza",
	["Guild"] = "Hermandad",
	["Zone"] = "Zona",
	["Realm"] = "Reino",
	["BattleTag"] = true,
	["Character"] = "Personaje",
	["not known"] = "se desconoce",
	["New conversation"] = "Nueva conversación",
	["Settings"] = "Configuración",
	["All windows"] = "Todas las ventanas",
	["Show every open conversation window side by side."] =
		"Muestra una junto a otra todas las ventanas de conversación abiertas.",
	["Click a window to go to it, or press Escape"] =
		"Haz clic en una ventana para ir a ella, o pulsa Escape",
	["Minimize"] = "Minimizar",
	["Close"] = "Cerrar",
	["Maximize"] = "Maximizar",
	["Restore"] = "Restaurar",
	["Pop out"] = "Separar",
	["Dock"] = "Acoplar",
	["Pin"] = "Fijar",
	["Unpin"] = "Desfijar",
	["Back"] = "Atrás",

	-- Redacción
	["Message %s..."] = "Mensaje para %s...",
	["Type a message..."] = "Escribe un mensaje...",
	["Send"] = "Enviar",
	["Emoji"] = "Emoji",
	["%d characters over the limit"] = "%d caracteres de más",
	["Will be sent as %d messages"] = "Se enviará en %d mensajes",

	-- Estado de las conversaciones
	["Today"] = "Hoy",
	["Yesterday"] = "Ayer",
	["Online"] = "Conectado",
	["Offline"] = "Desconectado",
	["Away"] = "Ausente",
	["Busy"] = "Ocupado",
	["Muted"] = "Silenciada",
	["Pinned"] = "Fijada",
	["You"] = "Tú",
	["Delivered"] = "Entregado",
	["Sending"] = "Enviando",
	["Not delivered"] = "No entregado",
	["%s is not online"] = "%s no está conectado",
	["There is no character named %s."] = "No existe ningún personaje llamado %s.",
	["Character names are 2 to 12 letters, with no spaces, numbers or punctuation."] =
		"Los nombres de personaje tienen de 2 a 12 letras, sin espacios, números ni signos.",
	["That realm name is not valid."] = "Ese nombre de reino no es válido.",
	["A BattleTag looks like Name#1234."] = "Un BattleTag es del tipo Nombre#1234.",
	["%d new messages"] = "%d mensajes nuevos",
	["1 new message"] = "1 mensaje nuevo",
	["Level %d"] = "Nivel %d",
	["Battle.net"] = true,

	-- Estados vacíos
	["No conversations yet"] = "Aún no hay conversaciones",
	["Whisper someone to start a conversation."] =
		"Susurra a alguien para empezar una conversación.",
	["Pick a conversation"] = "Elige una conversación",
	["Your whispers are kept here, one thread per player."] =
		"Tus susurros se guardan aquí, un hilo por jugador.",
	["No matches"] = "Sin resultados",
	["Try a different name or word."] = "Prueba con otro nombre u otra palabra.",
	["Start the conversation"] = "Empieza la conversación",
	["Say hi to %s."] = "Saluda a %s.",
	["History is off"] = "El historial está desactivado",
	["Enable it in Settings > History to keep messages."] =
		"Actívalo en Configuración > Historial para conservar los mensajes.",
	["Nothing to show"] = "No hay nada que mostrar",

	-- Menú contextual
	["Whisper"] = "Susurrar",
	["Invite to group"] = "Invitar al grupo",
	["Add friend"] = "Añadir a amigos",
	["Ignore"] = "Ignorar",
	["Copy name"] = "Copiar nombre",
	["Copy message"] = "Copiar mensaje",
	["Copy conversation"] = "Copiar conversación",
	["Export conversation"] = "Exportar conversación",
	["Clear history"] = "Borrar historial",
	["Mute conversation"] = "Silenciar conversación",
	["Unmute conversation"] = "Dejar de silenciar",
	["Pin conversation"] = "Fijar conversación",
	["Unpin conversation"] = "Desfijar conversación",
	["Close conversation"] = "Cerrar conversación",
	["Look up"] = "Consultar",
	["Mark as read"] = "Marcar como leída",
	["Mark as unread"] = "Marcar como no leída",
	["Copy URL"] = "Copiar URL",
	["Open in copy box"] = "Abrir en el cuadro de copia",

	-- Diálogos
	["Copy"] = "Copiar",
	["Press Ctrl+C to copy, then Esc to close."] =
		"Pulsa Ctrl+C para copiar y Esc para cerrar.",
	["Press Ctrl+C to copy, or save it to a file."] =
		"Pulsa Ctrl+C para copiar, o guárdalo en un archivo.",
	["Save to file"] = "Guardar en archivo",
	["Saved. It is in %s after your next reload or logout."] =
		"Guardado. Estará en %s tras recargar o salir.",
	["That conversation is too large to save."] =
		"Esa conversación es demasiado grande para guardarla.",
	["There was nothing to save."] = "No había nada que guardar.",
	["Export"] = "Exportar",
	["Plain text"] = "Texto sin formato",
	["BBCode"] = true,
	["Markdown"] = true,
	["CSV"] = true,
	["Clear this conversation?"] = "¿Borrar esta conversación?",
	["Clear all history?"] = "¿Borrar todo el historial?",
	["This removes %d stored messages. It cannot be undone."] =
		"Esto elimina %d mensajes guardados. No se puede deshacer.",
	["This removes every stored message in %d conversations. It cannot be undone."] =
		"Esto elimina todos los mensajes guardados de %d conversaciones. No se puede deshacer.",
	["Cancel"] = "Cancelar",
	["Confirm"] = "Confirmar",
	["Delete"] = "Eliminar",
	["That kind of link only opens from the game's own chat window."] = "Este tipo de enlace solo se abre desde la ventana de chat del juego.",
	["Size"] = "Tamaño",
	["Interface scale"] = "Escala de la interfaz",
	["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."] = "Hace más grandes o más pequeñas todas las ventanas del addon, texto incluido. Para cambiar solo una, arrastra su esquina.",
	["Automatic (Manrope)"] = "Automática (Manrope)",
	["Quick replies"] = "Respuestas rápidas",
	["On my way"] = "Voy en camino",
	["One moment, please"] = "Un momento, por favor",
	["Thank you!"] = "¡Gracias!",
	["Sorry, I am busy right now"] = "Lo siento, estoy ocupado",
	["Edit quick replies..."] = "Editar respuestas rápidas...",
	["Lines you send often. Choosing one puts it in the message box, ready to change. Leave a field empty to not use it."] = "Frases que envías a menudo. Al elegir una, se pone en el cuadro de mensaje, lista para cambiar. Un campo vacío no se usa.",
	["Restore the starters"] = "Restaurar las predeterminadas",
	["Lines you send often, one click away in the message box."] = "Frases que envías a menudo, a un clic en el cuadro de mensaje.",
	["Edit"] = "Editar",
	["Delete conversation"] = "Eliminar conversación",
	["Delete this conversation?"] = "¿Eliminar esta conversación?",
	["This removes the conversation with %s and its %d stored messages. It cannot be undone."] = "Esto elimina la conversación con %s y sus %d mensajes guardados. No se puede deshacer.",
	["Delete all conversations"] = "Eliminar todas las conversaciones",
	["Delete all conversations?"] = "¿Eliminar todas las conversaciones?",
	["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."] = "Esto elimina las %d conversaciones y todos los mensajes guardados. Los apodos se conservan. No se puede deshacer.",

	-- Categorías de ajustes
	["General"] = "General",
	["Appearance"] = "Apariencia",
	["Messages"] = "Mensajes",
	["History"] = "Historial",
	["Sounds"] = "Sonidos",
	["Notifications"] = "Notificaciones",
	["Animations"] = "Animaciones",
	["Tabs"] = "Pestañas",
	["Windows"] = "Ventanas",
	["Combat"] = "Combate",
	["Links"] = "Enlaces",
	["Emoticons"] = "Emoticones",
	["Advanced"] = "Avanzado",
	["Search settings"] = "Buscar en la configuración",
	["No settings match your search"] = "Ningún ajuste coincide con tu búsqueda",
	["Try a shorter word, or clear the search."] =
		"Prueba con una palabra más corta, o borra la búsqueda.",
	["Nothing here yet"] = "Aquí todavía no hay nada",

	-- Ajustes: general
	["Enable WhatTheWhisper"] = "Activar WhatTheWhisper",
	["Route whispers into the messenger instead of the default chat frame."] =
		"Lleva los susurros al mensajero en lugar de a la ventana de chat normal.",
	["Open on new whisper"] = "Abrir con cada susurro nuevo",
	["Show the messenger automatically when someone whispers you."] =
		"Muestra el mensajero automáticamente cuando alguien te susurra.",
	["Auto-switch to new conversations"] = "Cambiar solo a las conversaciones nuevas",
		"Apartarte de lo que estás leyendo está desactivado de serie.",
	["Minimap button"] = "Botón del minimapa",
	["Show a button on the minimap to toggle the messenger."] =
		"Muestra un botón en el minimapa para abrir y cerrar el mensajero.",
	["Keep messenger open in combat"] = "Mantener el mensajero abierto en combate",

	-- Ajustes: apariencia
	["Skin"] = "Aspecto",
	["Font"] = "Fuente",
	["Font size"] = "Tamaño de fuente",
	["Background opacity"] = "Opacidad del fondo",
	["Corner radius"] = "Radio de las esquinas",
	["Density"] = "Densidad",
	["Comfortable"] = "Holgada",
	["Compact"] = "Compacta",
	["Sidebar width"] = "Ancho de la barra lateral",
	["Use class colours"] = "Usar colores de clase",
	["Show timestamps"] = "Mostrar la hora",
	["24 hour"] = "24 horas",
	["12 hour"] = "12 horas",
	["Show avatars"] = "Mostrar avatares",
	["Avatar style"] = "Estilo de avatar",
	["Automatic"] = "Automático",
	["The game's chat font"] = "Fuente del chat del juego",
	["Class icon"] = "Icono de clase",
	["Initials"] = "Iniciales",
	["Chat bubbles"] = "Burbujas de chat",
	["Group messages"] = "Agrupar mensajes",
	["Collapse consecutive messages from the same player."] =
		"Agrupa los mensajes seguidos del mismo jugador.",
	["Show date separators"] = "Mostrar separadores de fecha",
	["Bubble opacity"] = "Opacidad de las burbujas",
	["Message spacing"] = "Espaciado entre mensajes",

	-- Ajustes: disposición
	["Layout"] = "Disposición",
	["Sidebar"] = "Barra lateral",
	["Tabbed"] = "Pestañas",
	["Hybrid"] = "Híbrida",
	["Close tabs after"] = "Cerrar pestañas tras",
	["Never"] = "Nunca",
	["%d minutes"] = "%d minutos",
	["Blink unread tabs"] = "Parpadeo en pestañas sin leer",
	["Open a tab for every conversation"] = "Abrir una pestaña por conversación",
	["Snap windows together"] = "Alinear las ventanas entre sí",
	["Lock window position"] = "Bloquear la posición de la ventana",
	["Remember window positions"] = "Recordar la posición de las ventanas",

	-- Ajustes: historial
	["Keep history"] = "Guardar historial",
	["Disabled"] = "Desactivado",
	["This session"] = "Esta sesión",
	["1 day"] = "1 día",
	["7 days"] = "7 días",
	["30 days"] = "30 días",
	["Unlimited"] = "Sin límite",
	["Max messages per conversation"] = "Máx. mensajes por conversación",
	["Max conversations"] = "Máx. conversaciones",
	["Stored messages: %d in %d conversations"] =
		"Mensajes guardados: %d en %d conversaciones",
	["Estimated size: %s"] = "Tamaño estimado: %s",
	["Clear all history"] = "Borrar todo el historial",

	-- Ajustes: sonidos
	["Sound for friends and guild"] = "Sonido para amigos y hermandad",
	["Same as other whispers"] = "Igual que otros susurros",
	["Friends, guildmates and Battle.net friends."] = "Amigos, miembros de la hermandad y amigos de Battle.net.",
	["%d unread"] = "%d sin leer",
	["No new messages"] = "No hay mensajes nuevos",
	["Repeat sound cooldown"] = "Espera entre sonidos repetidos",
	["%d seconds"] = "%d segundos",
	["Do not disturb"] = "No molestar",
	["Silence everything until you turn this off."] =
		"Silencia todo hasta que lo desactives.",
	["Mute in combat"] = "Silenciar en combate",
	["Mute in dungeons"] = "Silenciar en mazmorras",
	["Mute in raids"] = "Silenciar en bandas",
	["Mute in arenas"] = "Silenciar en arenas",
	["Mute in battlegrounds"] = "Silenciar en campos de batalla",
	["None"] = "Ninguno",
	["Custom file"] = "Archivo propio",

	-- Ajustes: notificaciones
	["Show toast notifications"] = "Mostrar avisos emergentes",
	["Toast position"] = "Posición de los avisos",
	["Not spam"] = "No es spam",
	["Mark as spam"] = "Marcar como spam",
	["Filtered"] = "Filtrado",
	["Spam filter"] = "Filtro de spam",
	["Filter whispers containing"] = "Filtrar susurros que contengan",
	["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] = "Palabras o frases separadas por comas. Solo se filtran desconocidos, nunca amigos, miembros de la hermandad ni nadie a quien hayas escrito. Los susurros filtrados se guardan, en silencio, al final de la lista.",
	["Also in dungeons, raids and PvP"] = "También en calabozos, bandas y JcJ",
	["Off: inside an instance a whisper only shows a card and plays its sound."] = "Desactivado: dentro de una instancia, un susurro solo muestra el aviso y su sonido.",
	["Invite to guild"] = "Invitar a la hermandad",
	["Hello! This is a test."] = "¡Hola! Esto es una prueba.",
	["Drag to move"] = "Arrastra para mover",
	["Right-click when done."] = "Clic derecho al terminar.",
	["Click to show"] = "Haz clic para mostrar",
	["Report"] = "Reportar",
	["Only whispers from this session can be reported."] = "Solo se pueden reportar susurros de esta sesión.",
	["Right-click %s, then choose Report in the menu."] = "Haz clic derecho en %s y elige Reportar en el menú.",
	["Where you put it"] = "Donde lo pusiste",
	["Move notifications"] = "Mover avisos",
	["Drag the sample anywhere on the screen. Right-click it when done."] = "Arrastra el ejemplo a cualquier lugar de la pantalla. Clic derecho al terminar.",
	["Move"] = "Mover",
	["Notification size"] = "Tamaño del aviso",
	["Show a test notification"] = "Mostrar un aviso de prueba",
	["Test"] = "Probar",
	["Top right"] = "Arriba a la derecha",
	["Top left"] = "Arriba a la izquierda",
	["Bottom right"] = "Abajo a la derecha",
	["Bottom left"] = "Abajo a la izquierda",
	["Toast duration"] = "Duración de los avisos",
	["Flash taskbar icon"] = "Parpadear el icono de la barra de tareas",
	["Show unread badge"] = "Mostrar el contador de no leídos",
	["Summarise repeated messages"] = "Resumir los mensajes repetidos",

	-- Ajustes: animaciones
	["Animation level"] = "Nivel de animación",
	["Off"] = "Desactivadas",
	["Reduced"] = "Reducidas",
	["Normal"] = "Normales",
	["Fancy"] = "Elaboradas",
	["Smooth scrolling"] = "Desplazamiento suave",

	-- Ajustes: combate
	["Entering combat"] = "Al entrar en combate",
	["Do nothing"] = "No hacer nada",
	["Fade conversations"] = "Atenuar las conversaciones",
	["Minimize conversations"] = "Minimizar las conversaciones",
	["Hide conversations"] = "Ocultar las conversaciones",
	["Leaving combat"] = "Al salir de combate",
	["Restore previous state"] = "Restaurar el estado anterior",
	["Stay hidden"] = "Seguir ocultas",
	["Combat fade opacity"] = "Opacidad al atenuar en combate",

	-- Ajustes: enlaces y emoticonos
	["Detect links"] = "Detectar enlaces",
	["Highlight links in messages and make them clickable."] =
		"Resalta los enlaces de los mensajes y permite hacer clic en ellos.",
	["Link colour"] = "Color de los enlaces",
	["Emoticon style"] = "Estilo de los emoticones",
	["Text"] = "Texto",
	["Coloured text"] = "Texto de color",
	["Images"] = "Imágenes",
	["Convert raid target markers"] = "Convertir las marcas de objetivo de banda",

	-- Ajustes: avanzado
	["Debug messages"] = "Mensajes de depuración",
	["Reset everything"] = "Restablecer todo",
	["Profile"] = "Perfil",
	["Diagnostics"] = "Diagnóstico",
	["Client"] = "Cliente",
	["Reset window positions"] = "Restablecer la posición de las ventanas",

	-- Selector de emoji
	["Smileys"] = "Caras",
	["Symbols"] = "Símbolos",
	["Markers"] = "Marcas",
	["Recent"] = "Recientes",

	-- Avisos
	["%s is offline. Message not delivered."] =
		"%s está desconectado. El mensaje no se ha entregado.",
	["Message too long, sent as %d parts."] =
		"Mensaje demasiado largo, enviado en %d partes.",

	-- Ayuda de los comandos
	["Commands:"] = "Comandos:",
	["/wtw - toggle the messenger"] = "/wtw - abre o cierra el mensajero",
	["Right-click for the list"] = "Clic derecho para ver la lista",
	["Mark all as read"] = "Marcar todo como leído",
	["Hide minimap button"] = "Ocultar el botón del minimapa",
	["/wtw config - open settings"] = "/wtw config - abre la configuración",
	["/wtw <name> - open a conversation"] = "/wtw <nombre> - abre una conversación",
	["/wtw clear - clear all history"] = "/wtw clear - borra todo el historial",
	["/wtw diag - print client diagnostics"] =
		"/wtw diag - muestra el diagnóstico del cliente",

	-- Etiquetas añadidas con el esquema de ajustes
	["Drop shadows"] = "Sombras",
	["Square"] = "Cuadradas",
	["Round"] = "Redondeadas",
	["Always"] = "Siempre",
	["Timestamp on hover"] = "Hora al pasar el mouse",
	["Maximum toasts"] = "Máx. avisos a la vez",
	["Show delivery state"] = "Mostrar el estado de entrega",
	["Show whether the server accepted each message you send."] =
		"Muestra si el servidor ha aceptado cada mensaje que envías.",
	["Mark read when focused"] = "Marcar como leída al ponerla en primer plano",
	["Reset all settings?"] = "¿Restablecer toda la configuración?",
	["Every option goes back to its default. Message history is not touched."] =
		"Cada opción vuelve a su valor inicial. El historial de mensajes no se toca.",
	["Reset"] = "Restablecer",
	["Enter a character name"] = "Escribe el nombre de un personaje",
	["Name"] = "Nombre",
	["Open"] = "Abrir",
	["Whisper a player"] = "Susurrar a un jugador",
	["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."] =
		"Algo ha fallado varias veces, así que los susurros vuelven a mostrarse en la ventana de chat. /wtw debug para más detalles.",
	["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."] =
		"Aquí los complementos no pueden leer los susurros, así que se muestran en la ventana de chat.",
	["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."] =
		"Aquí los complementos todavía no pueden leer los susurros. Están en la ventana de chat y aparecerán aquí cuando salgas.",
	["Whispers cannot be sent from here. Use the game's own chat box."] =
		"Desde aquí no se pueden enviar susurros. Usa el chat del juego.",
	["Keep whispers in the chat frame"] =
		"Mantener los susurros en la ventana de chat",
	["Show hidden message"] =
		"Mostrar el mensaje oculto",
	["Save"] =
		"Guardar",
	["Shown instead of their name, here only"] =
		"Se muestra en lugar de su nombre, solo aquí",
	["Nickname"] =
		"Apodo",
	["Remove nickname"] =
		"Quitar el apodo",
	["Change nickname"] =
		"Cambiar el apodo",
	["Add a nickname"] =
		"Ponerle un apodo",
	["Message hidden by the game's chat filter."] =
		"Mensaje oculto por el filtro de chat del juego.",
	["Your game gives every whisper its own chat tab, beside this window."] =
		"Tu juego le da a cada susurro su propia pestaña de chat, junto a esta ventana.",
	["The game opens its own whisper windows"] =
		"El juego abre sus propias ventanas de susurro",
	["Debug logging on."] = "Registro de depuración activado.",
	["Debug logging off."] = "Registro de depuración desactivado.",
	["/wtw show / hide - open or close the messenger"] =
		"/wtw show / hide - abre o cierra el mensajero",
	["/wtw debug - toggle developer logging"] =
		"/wtw debug - activa o desactiva el registro de desarrollo",
	["/wtw reset - restore default settings"] =
		"/wtw reset - restaura la configuración inicial",
	["WhatTheWhisper is ready. Type /wtw to open it."] =
		"WhatTheWhisper está listo. Escribe /wtw para abrirlo.",
	["Theme"] = "Tema",
	["Language"] = "Idioma",
	["Independent of the game's own language."] = "Independiente del idioma del juego.",
	["Languages this game client has no font for are not listed."] =
		"Los idiomas para los que este cliente no tiene ninguna fuente no aparecen en la lista.",
	["Typography"] = "Tipografía",
	["Show chat bubbles"] = "Mostrar burbujas de chat",
	["Mode"] = "Modo",
	["Nothing logged yet."] = "Todavía no hay nada registrado.",
	["/wtw debug log - show the last few entries"] =
		"/wtw debug log - muestra las últimas entradas",
	["Open when you start a whisper"] = "Abrir al empezar un susurro",
	["Typing /w in the default chat box opens that conversation here."] =
		"Escribir /w en el chat normal abre aquí esa conversación.",
	["A character here has a first and a second name, both letters only."] = "Aquí un personaje tiene nombre y apellido, ambos solo con letras.",
	["There are no public profile sites for this version of the game yet."] = "Todavía no hay sitios de perfiles públicos para esta versión del juego.",
	["The profile sites do not cover this region."] = "Los sitios de perfiles no cubren esta región.",
	["This realm's name cannot be turned into a web address here."] = "El nombre de este reino no se puede convertir aquí en una dirección web.",
	["Click an address, then press Ctrl+C to copy it."] = "Haz clic en una dirección y presiona Ctrl+C para copiarla.",
	["Remove friend"] = "Quitar amigo",
	["Unignore"] = "Dejar de ignorar",
	["Show whispers"] = "Mostrar susurros",
	["Messenger only"] = "Solo en el mensajero",
	["Messenger and chat"] = "Mensajero y chat",
	["For whispers you receive and whispers you send. Nothing is lost either way."] = "Para los susurros que recibes y los que envías. No se pierde nada en ningún caso.",
	["New whispers open"] = "Los susurros nuevos se abren",
	["In the messenger"] = "En el mensajero",
	["In their own window"] = "En su propia ventana",
	["Sent"] = "Enviado",
	["Send again"] = "Enviar de nuevo",
	["aka"] = "alias",
	["Could not add %s as a friend. Type /friend %s in the chat box instead."] =
		"No se pudo añadir a %s como amigo. Escribe /friend %s en el chat.",
	["%s is offline, or no character has that name."] =
		"%s está desconectado o no hay ningún personaje con ese nombre.",
	["More"] = "Más",
	["Next match"] = "Siguiente coincidencia",
	["Previous match"] = "Coincidencia anterior",
	["Also close the game's whisper tab"] = "Cerrar también la pestaña de susurro del juego",
	["Closing a conversation here also closes the game's own chat tab for that person."] =
		"Al cerrar aquí una conversación, también se cierra la pestaña de chat del juego para esa persona.",
	["Opening the messenger"] = "Abrir el mensajero",
	["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."] =
		"Con el mensajero abierto, un susurro nuevo te lleva a su conversación. Desactivado: espera en la lista.",
	["Names"] = "Nombres",
	["Automatic: only for players from another realm."] = "Automático: solo con jugadores de otro reino.",
	["Whispers"] = "Susurros",
	["Conversation list"] = "Lista de conversaciones",
	["How tall each row in the list is."] = "La altura de cada fila de la lista.",
	["Time and date"] = "Hora y fecha",
	["Pointing at a message still shows when it was sent."] =
		"Al señalar un mensaje sigue viéndose cuándo se envió.",
	["Clock"] = "Reloj",
	["Date format"] = "Formato de fecha",
	["For the date lines in a conversation and older entries in the list."] =
		"Para las líneas de fecha de una conversación y las entradas antiguas de la lista.",
	["Read and delivered"] = "Leído y entregado",
	["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."] =
		"Abrir una conversación la marca como leída. Desactivado: sigue sin leer hasta que la marques tú.",
	["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."] =
		"Barra lateral: todas las conversaciones en una lista. Pestañas: una por cada conversación abierta. Híbrida: ambas.",
	["Off: only conversations you open yourself get a tab."] =
		"Desactivado: solo tienen pestaña las conversaciones que abres tú.",
	["Read tabs nobody has written in for that long. Pinned ones stay."] =
		"Pestañas leídas en las que nadie ha escrito durante ese tiempo. Las fijadas se quedan.",
	["Conversation windows dragged close to another window line up with it."] =
		"Las ventanas de conversación que arrastras cerca de otra ventana se alinean con ella.",
	["Where the messenger was and how large, kept across logins."] =
		"Dónde estaba el mensajero y su tamaño, también entre sesiones.",
	["Past this, the oldest messages go first."] =
		"A partir de aquí, los mensajes más antiguos se borran primero.",
	["Past this, the conversations quiet the longest go first. Pinned ones are kept."] =
		"A partir de aquí, se borran primero las conversaciones que llevan más tiempo en silencio. Las fijadas se conservan.",
	["Sound while the messenger is closed"] = "Sonido con el mensajero cerrado",
	["Sound while the messenger is open"] = "Sonido con el mensajero abierto",
	["For a whisper in a conversation you are not looking at."] =
		"Para un susurro en una conversación que no estás mirando.",
	["Sound when someone says your name"] = "Sonido cuando alguien dice tu nombre",
	["Comes before all the others, in group chats and channels too."] =
		"Tiene prioridad sobre los demás, también en chats de grupo y canales.",
	["Sound when a conversation window opens"] = "Sonido al abrirse una ventana de conversación",
	["One sound per conversation in this time, however many messages arrive."] =
		"Un sonido por conversación en este tiempo, lleguen los mensajes que lleguen.",
	["Custom sound file"] = "Archivo de sonido propio",
	["Played by every sound set to Custom file. For example:"] =
		"Lo usa cada sonido puesto en «Archivo propio». Por ejemplo:",
	["A small card for a whisper you cannot see right now."] =
		"Una pequeña tarjeta para un susurro que ahora no ves.",
	["A card that stands for several messages says how many, as in (3)."] =
		"Una tarjeta que agrupa varios mensajes indica cuántos son, por ejemplo (3).",
	["Elsewhere"] = "Además",
	["The unread count on the minimap button."] = "El número de mensajes sin leer en el botón del minimapa.",
	["When a whisper arrives while the game is in the background."] =
		"Cuando llega un susurro con el juego en segundo plano.",
	["Open when you send a whisper"] = "Abrir al enviar un susurro",
	["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."] =
		"Un susurro enviado desde el chat normal, una macro u otro addon abre aquí su conversación. Desactivado: se guarda igualmente en el historial.",
	["Window layer"] = "Capa de la ventana",
	["Above the game's windows"] = "Por encima de las ventanas del juego",
	["Level with the game's windows"] = "Al mismo nivel que las ventanas del juego",
	["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."] =
		"Al mismo nivel, una bolsa o la ficha de personaje abiertas después tapan el mensajero hasta que haces clic en él.",
	["Choose a picture..."] = "Elegir imagen…",
	["Change picture..."] = "Cambiar imagen…",
	["Remove picture"] = "Quitar imagen",
	["Choose a picture"] = "Elegir imagen",
	["For %s. Only you see it."] = "Para %s. Solo la ves tú.",
	["This client has no icons to choose from."] = "Este cliente no tiene iconos para elegir.",
	["Use the default picture"] = "Usar la imagen predeterminada",
	["Group chats and channels"] = "Chats de grupo y canales",
	["With other WhatTheWhisper users"] = "Con otros usuarios de WhatTheWhisper",
	["Stop zone alerts"] = "Dejar de avisar de cambios de zona",
	["Tell me when they change zone"] = "Avisarme cuando cambie de zona",
	["%s is now in %s."] = "%s está ahora en %s.",
	["Has WhatTheWhisper"] = "Tiene WhatTheWhisper",
	["Message request"] = "Solicitud de mensaje",
	["Accept"] = "Aceptar",
	["Whisper %s"] = "Susurrar a %s",
	["Block %s..."] = "Bloquear a %s…",
	["Channel spam"] = "Spam en canales",
	["Hide channel spam"] = "Ocultar spam de canales",
	["In the messenger and the game's chat"] = "En el mensajero y en el chat del juego",
	["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."] =
		"Solo Comercio, General y otros canales. Los susurros y los chats de hermandad, grupo y banda nunca se tocan, y en míticas+, combates contra jefes y JcJ no se oculta nada del chat del juego.",
	["Sales and boosting"] = "Ventas y boosts",
	["Boosts, carries, gold and cheap services."] = "Boosts, carreos, oro y servicios baratos.",
	["Guild recruitment"] = "Reclutamiento de hermandades",
	["Guilds and communities looking for members."] = "Hermandades y comunidades que buscan miembros.",
	["WTS, WTB and LFW"] = "WTS, WTB y LFW",
	["Every buy and sell line. Trade chat is mostly these, so this one is off by default."] =
		"Cada línea de compra y venta. El chat de Comercio es casi todo esto, así que está desactivado por defecto.",
	["Link spam"] = "Spam de enlaces",
	["Lines made of four or more links, and the joke links that go round."] =
		"Líneas de cuatro o más enlaces, y los enlaces de broma que circulan.",
	["Also hide channel lines containing"] = "Ocultar también líneas de canal que contengan",
	["Words or phrases, separated by commas."] = "Palabras o frases separadas por comas.",
	["Group chats"] = "Chats de grupo",
	["Channels"] = "Canales",
	["Channel"] = "Canal",
	["Group chat"] = "Chat de grupo",
	["Party"] = "Grupo",
	["Raid"] = "Banda",
	["Instance"] = "Estancia",
	["Officer"] = "Oficiales",
	["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."] =
		"Chat de grupo, banda, estancia, hermandad y oficiales como conversaciones propias. Siguen también en el chat del juego y solo suenan cuando alguien dice tu nombre.",
	["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."] =
		"Comercio, General, BuscarGrupo y tus propios canales como conversaciones. Solo cuentan como no leídos cuando alguien dice tu nombre.",
	["typing..."] = "escribiendo…",
	["Seen"] = "Visto",
	["React"] = "Reaccionar",
	["Remove reaction"] = "Quitar reacción",
	["Okay"] = true,
	["Love"] = "Me encanta",
	["Haha"] = true,
	["Wow"] = true,
	["Sad"] = "Triste",
	["Fire"] = "Fuego",
	["Talk to WhatTheWhisper on the other end"] = "Hablar con el WhatTheWhisper del otro lado",
	["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."] =
		"Reacciones, «escribiendo» y «Visto» con quien también usa este addon. Nunca se envía a nadie más.",
	["Typing indicator"] = "Indicador de escritura",
	["Show when they are typing, and let them see when you are."] =
		"Mostrar cuándo escriben y dejar que vean cuándo escribes tú.",
	["Read receipts"] = "Confirmaciones de lectura",
	["Show Seen under your message, and let them see when you have read theirs."] =
		"Mostrar «Visto» bajo tu mensaje y dejar que vean cuándo has leído los suyos.",
	["Reply"] = "Responder",
	["Cancel reply"] = "Cancelar respuesta",
	["Requests"] = "Solicitudes",
	["Request"] = "Solicitud",
	["Accept request"] = "Aceptar solicitud",
	["Blocked"] = "Bloqueado",
	["Unblock"] = "Desbloquear",
	["Block..."] = "Bloquear…",
	["Block for a day"] = "Bloquear un día",
	["Block for a week"] = "Bloquear una semana",
	["Block for good"] = "Bloquear para siempre",
	["Message requests"] = "Solicitudes de mensaje",
	["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."] =
		"El primer susurro de un desconocido espera en silencio en Solicitudes hasta que lo aceptes o respondas. Los amigos, compañeros de hermandad y amigos de Battle.net nunca se retienen.",
	["Blocked players"] = "Jugadores bloqueados",
	["Unblock everyone"] = "Desbloquear a todos",
	["Stop online alerts"] = "Dejar de avisar de conexiones",
	["Tell me when they come online"] = "Avisarme cuando se conecte",
	["%s is now online."] = "%s se ha conectado.",
	["Zone in the list"] = "Zona en la lista",
	["Where friends and guildmates are, beside their name."] =
		"Dónde están tus amigos y compañeros de hermandad, junto a su nombre.",
	["Note"] = "Nota",
	["Add a note"] = "Añadir nota",
	["Edit note"] = "Editar nota",
	["Remove note"] = "Quitar nota",
	["Only you can see this"] = "Solo tú puedes verlo",
	["Attach to the minimap"] = "Fijar al minimapa",
	["Place anywhere on screen"] = "Colocar en cualquier parte de la pantalla",
	["Button position"] = "Posición del botón",
	["On the minimap"] = "En el minimapa",
	["Anywhere on screen"] = "En cualquier parte de la pantalla",
	["Drag the button to move it. Off the minimap it can go anywhere."] =
		"Arrastra el botón para moverlo. Fuera del minimapa puede ir a cualquier parte.",
	["WhatTheWhisper is still loading. Try again in a moment."] =
		"WhatTheWhisper aún se está cargando. Vuelve a intentarlo en un momento.",
	["Done"] = "Hecho",
	["Select several"] = "Seleccionar varias",
	["Select all"] = "Seleccionar todas",
	["Select none"] = "No seleccionar ninguna",
	["Delete (%d)"] = "Eliminar (%d)",
	["Delete %d conversations?"] = "¿Eliminar %d conversaciones?",
	["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."] =
		"Esto elimina %d conversaciones y sus %d mensajes guardados. Los apodos se conservan. No se puede deshacer.",
	["Jump to latest"] = "Ir a lo más reciente",
	["New messages"] = "Mensajes nuevos",
	["Save as quick reply"] = "Guardar como respuesta rápida",
	["Saved as a quick reply."] = "Guardado como respuesta rápida.",
	["That is already one of your quick replies."] = "Ya es una de tus respuestas rápidas.",
	["Your quick replies are full. Remove one first."] =
		"Tus respuestas rápidas están llenas. Quita una primero.",
	["Delete message"] = "Eliminar mensaje",
	["The message is removed from your history. It is not removed for %s."] =
		"El mensaje se elimina de tu historial. No se elimina para %s.",
	["Nicknames"] = "Apodos",
	["After the name"] = "Después del nombre",
	["Before the name"] = "Antes del nombre",
	["Instead of the name"] = "En lugar del nombre",
	["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."] =
		"Cómo muestran la lista y la cabecera de la conversación un apodo que has puesto. Con «En lugar del nombre», al señalar su imagen en la cabecera se sigue viendo quién es.",
	["Battle.net friend"] = "Amigo de Battle.net",
})
