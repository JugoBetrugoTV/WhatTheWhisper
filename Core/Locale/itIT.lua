-- WhatTheWhisper -- Italiano.
--
-- `true` significa "uguale all'inglese", scritto di proposito: il nome di un
-- prodotto o di un formato non si traduce, e dirlo qui è la differenza fra
-- "l'abbiamo deciso" e "qualcuno ha dimenticato la riga".

local _, ns = ...

ns.RegisterLocale("itIT", {
	-- Finestra
	["WhatTheWhisper"] = true,
	["Conversations"] = "Conversazioni",
	["Search conversations"] = "Cerca conversazioni",
	["Search messages"] = "Cerca messaggi",
	["Character details"] = "Dettagli del personaggio",
	["Class, level, guild, zone and realm under the header."] =
		"Classe, livello, gilda, zona e reame sotto l'intestazione.",
	["Class"] = "Classe",
	["Race"] = "Razza",
	["Guild"] = "Gilda",
	["Zone"] = "Zona",
	["Realm"] = "Reame",
	["BattleTag"] = true,
	["Character"] = "Personaggio",
	["not known"] = "non si sa",
	["New conversation"] = "Nuova conversazione",
	["Settings"] = "Impostazioni",
	["All windows"] = "Tutte le finestre",
	["Show every open conversation window side by side."] =
		"Mostra affiancate tutte le finestre di conversazione aperte.",
	["Click a window to go to it, or press Escape"] =
		"Clicca una finestra per andarci, oppure premi Esc",
	["Minimize"] = "Riduci a icona",
	["Close"] = "Chiudi",
	["Maximize"] = "Ingrandisci",
	["Restore"] = "Ripristina",
	["Pop out"] = "Stacca",
	["Dock"] = "Aggancia",
	["Pin"] = "Fissa",
	["Unpin"] = "Libera",
	["Back"] = "Indietro",

	-- Composizione
	["Message %s..."] = "Messaggio per %s...",
	["Type a message..."] = "Scrivi un messaggio...",
	["Send"] = "Invia",
	["Emoji"] = "Emoji",
	["%d characters over the limit"] = "%d caratteri di troppo",
	["Will be sent as %d messages"] = "Verrà inviato in %d messaggi",

	-- Stato delle conversazioni
	["Today"] = "Oggi",
	["Yesterday"] = "Ieri",
	["Online"] = "Online",
	["Offline"] = "Offline",
	["Away"] = "Assente",
	["Busy"] = "Occupato",
	["Muted"] = "Silenziata",
	["Pinned"] = "Fissata",
	["You"] = "Tu",
	["Delivered"] = "Consegnato",
	["Sending"] = "Invio in corso",
	["Not delivered"] = "Non consegnato",
	["%s is not online"] = "%s non è online",
	["There is no character named %s."] = "Non esiste nessun personaggio di nome %s.",
	["Character names are 2 to 12 letters, with no spaces, numbers or punctuation."] =
		"I nomi dei personaggi hanno da 2 a 12 lettere, senza spazi, numeri o punteggiatura.",
	["That realm name is not valid."] = "Quel nome di reame non è valido.",
	["A BattleTag looks like Name#1234."] = "Un BattleTag è del tipo Nome#1234.",
	["%d new messages"] = "%d nuovi messaggi",
	["1 new message"] = "1 nuovo messaggio",
	["Level %d"] = "Livello %d",
	["Battle.net"] = true,

	-- Stati vuoti
	["No conversations yet"] = "Ancora nessuna conversazione",
	["Whisper someone to start a conversation."] =
		"Sussurra a qualcuno per iniziare una conversazione.",
	["Pick a conversation"] = "Scegli una conversazione",
	["Your whispers are kept here, one thread per player."] =
		"I tuoi sussurri restano qui, una conversazione per giocatore.",
	["No matches"] = "Nessun risultato",
	["Try a different name or word."] = "Prova un altro nome o un'altra parola.",
	["Start the conversation"] = "Inizia la conversazione",
	["Say hi to %s."] = "Saluta %s.",
	["History is off"] = "La cronologia è disattivata",
	["Enable it in Settings > History to keep messages."] =
		"Attivala in Impostazioni > Cronologia per conservare i messaggi.",
	["Nothing to show"] = "Niente da mostrare",

	-- Menu contestuale
	["Whisper"] = "Sussurra",
	["Invite to group"] = "Invita nel gruppo",
	["Add friend"] = "Aggiungi agli amici",
	["Ignore"] = "Ignora",
	["Copy name"] = "Copia il nome",
	["Copy message"] = "Copia il messaggio",
	["Copy conversation"] = "Copia la conversazione",
	["Export conversation"] = "Esporta la conversazione",
	["Clear history"] = "Cancella la cronologia",
	["Mute conversation"] = "Silenzia la conversazione",
	["Unmute conversation"] = "Riattiva la conversazione",
	["Pin conversation"] = "Fissa la conversazione",
	["Unpin conversation"] = "Libera la conversazione",
	["Close conversation"] = "Chiudi la conversazione",
	["Look up"] = "Cerca",
	["Mark as read"] = "Segna come letta",
	["Mark as unread"] = "Segna come da leggere",
	["Copy URL"] = "Copia l'URL",
	["Open in copy box"] = "Apri nella casella di copia",

	-- Finestre di dialogo
	["Copy"] = "Copia",
	["Press Ctrl+C to copy, then Esc to close."] =
		"Premi Ctrl+C per copiare, poi Esc per chiudere.",
	["Press Ctrl+C to copy, or save it to a file."] =
		"Premi Ctrl+C per copiare, oppure salvalo su file.",
	["Save to file"] = "Salva su file",
	["Saved. It is in %s after your next reload or logout."] =
		"Salvato. Lo trovi in %s dopo il prossimo ricaricamento o logout.",
	["That conversation is too large to save."] =
		"Quella conversazione è troppo grande per essere salvata.",
	["There was nothing to save."] = "Non c'era niente da salvare.",
	["Export"] = "Esporta",
	["Plain text"] = "Testo semplice",
	["BBCode"] = true,
	["Markdown"] = true,
	["CSV"] = true,
	["Clear this conversation?"] = "Cancellare questa conversazione?",
	["Clear all history?"] = "Cancellare tutta la cronologia?",
	["This removes %d stored messages. It cannot be undone."] =
		"Questo elimina %d messaggi salvati. Non si può annullare.",
	["This removes every stored message in %d conversations. It cannot be undone."] =
		"Questo elimina tutti i messaggi salvati in %d conversazioni. Non si può annullare.",
	["Cancel"] = "Annulla",
	["Confirm"] = "Conferma",
	["Delete"] = "Elimina",
	["That kind of link only opens from the game's own chat window."] = "Questo tipo di link si apre solo dalla finestra di chat del gioco.",
	["Size"] = "Dimensione",
	["Interface scale"] = "Scala dell'interfaccia",
	["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."] = "Ingrandisce o riduce tutte le finestre dell'addon, testo compreso. Per cambiarne una sola, trascina il suo angolo.",
	["Automatic (Manrope)"] = "Automatico (Manrope)",
	["Quick replies"] = "Risposte rapide",
	["On my way"] = "Sto arrivando",
	["One moment, please"] = "Un attimo, per favore",
	["Thank you!"] = "Grazie!",
	["Sorry, I am busy right now"] = "Scusa, sono occupato",
	["Edit quick replies..."] = "Modifica risposte rapide...",
	["Lines you send often. Choosing one puts it in the message box, ready to change. Leave a field empty to not use it."] = "Frasi che invii spesso. Sceglierne una la inserisce nel campo del messaggio, pronta da modificare. Un campo vuoto non viene usato.",
	["Restore the starters"] = "Ripristina le predefinite",
	["Lines you send often, one click away in the message box."] = "Frasi inviate spesso, a un clic nel campo del messaggio.",
	["Edit"] = "Modifica",
	["Delete conversation"] = "Elimina conversazione",
	["Delete this conversation?"] = "Eliminare questa conversazione?",
	["This removes the conversation with %s and its %d stored messages. It cannot be undone."] = "Questo elimina la conversazione con %s e i suoi %d messaggi salvati. Non si può annullare.",
	["Delete all conversations"] = "Elimina tutte le conversazioni",
	["Delete all conversations?"] = "Eliminare tutte le conversazioni?",
	["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."] = "Questo elimina tutte le %d conversazioni e ogni messaggio salvato. I soprannomi vengono mantenuti. Non si può annullare.",

	-- Categorie delle impostazioni
	["General"] = "Generale",
	["Appearance"] = "Aspetto",
	["Messages"] = "Messaggi",
	["History"] = "Cronologia",
	["Sounds"] = "Suoni",
	["Notifications"] = "Notifiche",
	["Animations"] = "Animazioni",
	["Tabs"] = "Schede",
	["Windows"] = "Finestre",
	["Combat"] = "Combattimento",
	["Links"] = "Collegamenti",
	["Emoticons"] = "Faccine",
	["Advanced"] = "Avanzate",
	["Search settings"] = "Cerca nelle impostazioni",
	["No settings match your search"] = "Nessuna impostazione corrisponde alla ricerca",
	["Try a shorter word, or clear the search."] =
		"Prova una parola più corta, oppure svuota la ricerca.",
	["Nothing here yet"] = "Qui non c'è ancora niente",

	-- Impostazioni: generale
	["Enable WhatTheWhisper"] = "Attiva WhatTheWhisper",
	["Route whispers into the messenger instead of the default chat frame."] =
		"Porta i sussurri nel messenger invece che nella finestra di chat normale.",
	["Open on new whisper"] = "Apri a ogni nuovo sussurro",
	["Show the messenger automatically when someone whispers you."] =
		"Mostra il messenger da solo quando qualcuno ti sussurra.",
	["Auto-switch to new conversations"] = "Passa da solo alle nuove conversazioni",
		"Spostarti da quello che stai leggendo è disattivato di serie.",
	["Minimap button"] = "Pulsante sulla minimappa",
	["Show a button on the minimap to toggle the messenger."] =
		"Mostra un pulsante sulla minimappa per aprire e chiudere il messenger.",
	["Keep messenger open in combat"] = "Tieni il messenger aperto in combattimento",

	-- Impostazioni: aspetto
	["Skin"] = "Stile",
	["Font"] = "Carattere",
	["Font size"] = "Dimensione del carattere",
	["Background opacity"] = "Opacità dello sfondo",
	["Corner radius"] = "Raggio degli angoli",
	["Density"] = "Densità",
	["Comfortable"] = "Comoda",
	["Compact"] = "Compatta",
	["Sidebar width"] = "Larghezza della barra laterale",
	["Use class colours"] = "Usa i colori delle classi",
	["Show timestamps"] = "Mostra l'orario",
	["24 hour"] = "24 ore",
	["12 hour"] = "12 ore",
	["Show avatars"] = "Mostra gli avatar",
	["Avatar style"] = "Stile degli avatar",
	["Automatic"] = "Automatico",
	["The game's chat font"] = "Carattere della chat del gioco",
	["Class icon"] = "Icona della classe",
	["Initials"] = "Iniziali",
	["Chat bubbles"] = "Fumetti",
	["Group messages"] = "Raggruppa i messaggi",
	["Collapse consecutive messages from the same player."] =
		"Unisce i messaggi consecutivi dello stesso giocatore.",
	["Show date separators"] = "Mostra i separatori di data",
	["Bubble opacity"] = "Opacità dei fumetti",
	["Message spacing"] = "Spaziatura fra i messaggi",

	-- Impostazioni: disposizione
	["Layout"] = "Disposizione",
	["Sidebar"] = "Barra laterale",
	["Tabbed"] = "A schede",
	["Hybrid"] = "Ibrida",
	["Close tabs after"] = "Chiudi le schede dopo",
	["Never"] = "Mai",
	["%d minutes"] = "%d minuti",
	["Blink unread tabs"] = "Fai lampeggiare le schede da leggere",
	["Open a tab for every conversation"] = "Apri una scheda per ogni conversazione",
	["Snap windows together"] = "Aggancia le finestre fra loro",
	["Lock window position"] = "Blocca la posizione della finestra",
	["Remember window positions"] = "Ricorda la posizione delle finestre",

	-- Impostazioni: cronologia
	["Keep history"] = "Conserva la cronologia",
	["Disabled"] = "Disattivata",
	["This session"] = "Questa sessione",
	["1 day"] = "1 giorno",
	["7 days"] = "7 giorni",
	["30 days"] = "30 giorni",
	["Unlimited"] = "Senza limite",
	["Max messages per conversation"] = "Max messaggi per conversazione",
	["Max conversations"] = "Max conversazioni",
	["Stored messages: %d in %d conversations"] =
		"Messaggi salvati: %d in %d conversazioni",
	["Estimated size: %s"] = "Dimensione stimata: %s",
	["Clear all history"] = "Cancella tutta la cronologia",

	-- Impostazioni: suoni
	["Sound for friends and guild"] = "Suono per amici e gilda",
	["Same as other whispers"] = "Come gli altri sussurri",
	["Friends, guildmates and Battle.net friends."] = "Amici, membri della gilda e amici Battle.net.",
	["%d unread"] = "%d da leggere",
	["No new messages"] = "Nessun nuovo messaggio",
	["Repeat sound cooldown"] = "Attesa fra suoni ripetuti",
	["%d seconds"] = "%d secondi",
	["Do not disturb"] = "Non disturbare",
	["Silence everything until you turn this off."] =
		"Silenzia tutto finché non lo disattivi.",
	["Mute in combat"] = "Silenzia in combattimento",
	["Mute in dungeons"] = "Silenzia nei dungeon",
	["Mute in raids"] = "Silenzia nelle incursioni",
	["Mute in arenas"] = "Silenzia nelle arene",
	["Mute in battlegrounds"] = "Silenzia nei campi di battaglia",
	["None"] = "Nessuno",
	["Custom file"] = "File personale",

	-- Impostazioni: notifiche
	["Show toast notifications"] = "Mostra gli avvisi a comparsa",
	["Toast position"] = "Posizione degli avvisi",
	["Not spam"] = "Non è spam",
	["Mark as spam"] = "Segna come spam",
	["Filtered"] = "Filtrato",
	["Spam filter"] = "Filtro spam",
	["Filter whispers containing"] = "Filtra i sussurri che contengono",
	["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] = "Parole o frasi separate da virgole. Vengono filtrati solo gli sconosciuti, mai amici, membri della gilda o chiunque tu abbia scritto. I sussurri filtrati restano, in silenzio, in fondo all'elenco.",
	["Also in dungeons, raids and PvP"] = "Anche in spedizioni, incursioni e PvP",
	["Off: inside an instance a whisper only shows a card and plays its sound."] = "Disattivato: in un'istanza un sussurro mostra solo l'avviso e riproduce il suo suono.",
	["Invite to guild"] = "Invita nella gilda",
	["Hello! This is a test."] = "Ciao! Questa è una prova.",
	["Drag to move"] = "Trascina per spostare",
	["Right-click when done."] = "Clic destro per finire.",
	["Click to show"] = "Clicca per mostrare",
	["Report"] = "Segnala",
	["Only whispers from this session can be reported."] = "Si possono segnalare solo i sussurri di questa sessione.",
	["Right-click %s, then choose Report in the menu."] = "Clic destro su %s, poi scegli Segnala nel menu.",
	["Where you put it"] = "Dove l'hai messo",
	["Move notifications"] = "Sposta gli avvisi",
	["Drag the sample anywhere on the screen. Right-click it when done."] = "Trascina l'esempio in qualsiasi punto dello schermo. Clic destro per finire.",
	["Move"] = "Sposta",
	["Notification size"] = "Dimensione degli avvisi",
	["Show a test notification"] = "Mostra un avviso di prova",
	["Test"] = "Prova",
	["Top right"] = "In alto a destra",
	["Top left"] = "In alto a sinistra",
	["Bottom right"] = "In basso a destra",
	["Bottom left"] = "In basso a sinistra",
	["Toast duration"] = "Durata degli avvisi",
	["Flash taskbar icon"] = "Fai lampeggiare l'icona nella barra",
	["Show unread badge"] = "Mostra il contatore dei non letti",
	["Summarise repeated messages"] = "Riassumi i messaggi ripetuti",

	-- Impostazioni: animazioni
	["Animation level"] = "Livello delle animazioni",
	["Off"] = "Spente",
	["Reduced"] = "Ridotte",
	["Normal"] = "Normali",
	["Fancy"] = "Elaborate",
	["Smooth scrolling"] = "Scorrimento fluido",

	-- Impostazioni: combattimento
	["Entering combat"] = "All'inizio del combattimento",
	["Do nothing"] = "Non fare niente",
	["Fade conversations"] = "Sfuma le conversazioni",
	["Minimize conversations"] = "Riduci a icona le conversazioni",
	["Hide conversations"] = "Nascondi le conversazioni",
	["Leaving combat"] = "Alla fine del combattimento",
	["Restore previous state"] = "Ripristina lo stato precedente",
	["Stay hidden"] = "Resta nascosto",
	["Combat fade opacity"] = "Opacità in combattimento",

	-- Impostazioni: collegamenti e faccine
	["Detect links"] = "Riconosci i collegamenti",
	["Highlight links in messages and make them clickable."] =
		"Evidenzia i collegamenti nei messaggi e li rende cliccabili.",
	["Link colour"] = "Colore dei collegamenti",
	["Emoticon style"] = "Stile delle faccine",
	["Text"] = "Testo",
	["Coloured text"] = "Testo colorato",
	["Images"] = "Immagini",
	["Convert raid target markers"] = "Converti i simboli bersaglio",

	-- Impostazioni: avanzate
	["Debug messages"] = "Messaggi di debug",
	["Reset everything"] = "Reimposta tutto",
	["Profile"] = "Profilo",
	["Diagnostics"] = "Diagnostica",
	["Client"] = "Client",
	["Reset window positions"] = "Reimposta la posizione delle finestre",

	-- Selettore di emoji
	["Smileys"] = "Faccine",
	["Symbols"] = "Simboli",
	["Markers"] = "Simboli bersaglio",
	["Recent"] = "Recenti",

	-- Avvisi
	["%s is offline. Message not delivered."] =
		"%s è offline. Messaggio non consegnato.",
	["Message too long, sent as %d parts."] =
		"Messaggio troppo lungo, inviato in %d parti.",

	-- Aiuto dei comandi
	["Commands:"] = "Comandi:",
	["/wtw - toggle the messenger"] = "/wtw - apre o chiude il messenger",
	["Right-click for the list"] = "Clic destro per l'elenco",
	["Mark all as read"] = "Segna tutto come letto",
	["Hide minimap button"] = "Nascondi il pulsante sulla minimappa",
	["/wtw config - open settings"] = "/wtw config - apre le impostazioni",
	["/wtw <name> - open a conversation"] = "/wtw <nome> - apre una conversazione",
	["/wtw clear - clear all history"] = "/wtw clear - cancella tutta la cronologia",
	["/wtw diag - print client diagnostics"] =
		"/wtw diag - mostra la diagnostica del client",

	-- Etichette aggiunte con lo schema delle impostazioni
	["Drop shadows"] = "Ombre",
	["Square"] = "Quadrati",
	["Round"] = "Arrotondati",
	["Always"] = "Sempre",
	["Timestamp on hover"] = "Orario al passaggio del mouse",
	["Maximum toasts"] = "Max avvisi insieme",
	["Show delivery state"] = "Mostra lo stato di consegna",
	["Show whether the server accepted each message you send."] =
		"Mostra se il server ha accettato ogni messaggio che invii.",
	["Mark read when focused"] = "Segna come letta quando è in primo piano",
	["Reset all settings?"] = "Reimpostare tutte le impostazioni?",
	["Every option goes back to its default. Message history is not touched."] =
		"Ogni opzione torna al valore iniziale. La cronologia dei messaggi non viene toccata.",
	["Reset"] = "Reimposta",
	["Enter a character name"] = "Scrivi il nome di un personaggio",
	["Name"] = "Nome",
	["Open"] = "Apri",
	["Whisper a player"] = "Sussurra a un giocatore",
	["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."] =
		"Qualcosa è andato storto più volte, quindi i sussurri tornano nella finestra di chat. /wtw debug per i dettagli.",
	["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."] =
		"Qui gli addon non possono leggere i sussurri, perciò vengono mostrati nella finestra di chat.",
	["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."] =
		"Qui gli addon non possono ancora leggere i sussurri. Sono nella finestra di chat e compariranno qui quando esci.",
	["Whispers cannot be sent from here. Use the game's own chat box."] =
		"Da qui non si possono inviare sussurri. Usa la chat del gioco.",
	["Keep whispers in the chat frame"] =
		"Tieni i sussurri nella finestra di chat",
	["Show hidden message"] =
		"Mostra il messaggio nascosto",
	["Save"] =
		"Salva",
	["Shown instead of their name, here only"] =
		"Mostrato al posto del loro nome, solo qui",
	["Nickname"] =
		"Soprannome",
	["Remove nickname"] =
		"Togli il soprannome",
	["Change nickname"] =
		"Cambia il soprannome",
	["Add a nickname"] =
		"Dai un soprannome",
	["Message hidden by the game's chat filter."] =
		"Messaggio nascosto dal filtro chat del gioco.",
	["Your game gives every whisper its own chat tab, beside this window."] =
		"Il tuo gioco dà a ogni sussurro una scheda di chat tutta sua, accanto a questa finestra.",
	["The game opens its own whisper windows"] =
		"Il gioco apre finestre di sussurro tutte sue",
	["Debug logging on."] = "Registro di debug attivo.",
	["Debug logging off."] = "Registro di debug disattivato.",
	["/wtw show / hide - open or close the messenger"] =
		"/wtw show / hide - apre o chiude il messenger",
	["/wtw debug - toggle developer logging"] =
		"/wtw debug - attiva o disattiva il registro di sviluppo",
	["/wtw reset - restore default settings"] =
		"/wtw reset - ripristina le impostazioni iniziali",
	["WhatTheWhisper is ready. Type /wtw to open it."] =
		"WhatTheWhisper è pronto. Scrivi /wtw per aprirlo.",
	["Theme"] = "Tema",
	["Language"] = "Lingua",
	["Independent of the game's own language."] = "Indipendente dalla lingua del gioco.",
	["Languages this game client has no font for are not listed."] =
		"Le lingue per cui questo client non ha alcun carattere non vengono elencate.",
	["Typography"] = "Tipografia",
	["Show chat bubbles"] = "Mostra i fumetti",
	["Mode"] = "Modalità",
	["Nothing logged yet."] = "Non c'è ancora niente nel registro.",
	["/wtw debug log - show the last few entries"] =
		"/wtw debug log - mostra le ultime voci",
	["Open when you start a whisper"] = "Apri quando inizi un sussurro",
	["Typing /w in the default chat box opens that conversation here."] =
		"Scrivere /w nella chat normale apre qui quella conversazione.",
	["A character here has a first and a second name, both letters only."] = "Qui un personaggio ha un nome e un cognome, entrambi solo lettere.",
	["There are no public profile sites for this version of the game yet."] = "Non ci sono ancora siti di profili pubblici per questa versione del gioco.",
	["The profile sites do not cover this region."] = "I siti di profili non coprono questa regione.",
	["This realm's name cannot be turned into a web address here."] = "Il nome di questo reame non può essere trasformato qui in un indirizzo web.",
	["Click an address, then press Ctrl+C to copy it."] = "Fai clic su un indirizzo, poi premi Ctrl+C per copiarlo.",
	["Remove friend"] = "Rimuovi amico",
	["Unignore"] = "Non ignorare più",
	["Show whispers"] = "Mostra sussurri",
	["Messenger only"] = "Solo nel messenger",
	["Messenger and chat"] = "Messenger e chat",
	["For whispers you receive and whispers you send. Nothing is lost either way."] = "Vale per i sussurri ricevuti e per quelli inviati. In nessun caso si perde qualcosa.",
	["New whispers open"] = "I nuovi sussurri si aprono",
	["In the messenger"] = "Nel messenger",
	["In their own window"] = "In una finestra propria",
	["Sent"] = "Inviato",
	["Send again"] = "Invia di nuovo",
	["aka"] = "alias",
	["Could not add %s as a friend. Type /friend %s in the chat box instead."] =
		"Impossibile aggiungere %s agli amici. Scrivi invece /friend %s nella chat.",
	["%s is offline, or no character has that name."] =
		"%s non è in linea, oppure nessun personaggio ha quel nome.",
	["More"] = "Altro",
	["Next match"] = "Risultato successivo",
	["Previous match"] = "Risultato precedente",
	["Also close the game's whisper tab"] = "Chiudi anche la scheda sussurri del gioco",
	["Closing a conversation here also closes the game's own chat tab for that person."] =
		"Chiudere qui una conversazione chiude anche la scheda chat del gioco per quella persona.",
	["Opening the messenger"] = "Apertura del messenger",
	["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."] =
		"Con il messenger aperto, un nuovo sussurro ti porta alla sua conversazione. Spento: resta in attesa nella lista.",
	["Names"] = "Nomi",
	["Automatic: only for players from another realm."] = "Automatico: solo per giocatori di un altro reame.",
	["Whispers"] = "Sussurri",
	["Conversation list"] = "Lista conversazioni",
	["How tall each row in the list is."] = "Quanto è alta ogni riga della lista.",
	["Time and date"] = "Ora e data",
	["Pointing at a message still shows when it was sent."] =
		"Passando sopra un messaggio si vede comunque quando è arrivato.",
	["Clock"] = "Orologio",
	["Date format"] = "Formato data",
	["For the date lines in a conversation and older entries in the list."] =
		"Per le righe di data in una conversazione e le voci più vecchie nella lista.",
	["Read and delivered"] = "Letto e consegnato",
	["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."] =
		"Aprire una conversazione la segna come letta. Spento: resta non letta finché non la segni tu.",
	["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."] =
		"Barra laterale: tutte le conversazioni in una lista. Schede: una scheda per ogni conversazione aperta. Ibrida: entrambe.",
	["Off: only conversations you open yourself get a tab."] =
		"Spento: solo le conversazioni che apri tu hanno una scheda.",
	["Read tabs nobody has written in for that long. Pinned ones stay."] =
		"Schede lette in cui nessuno scrive da così tanto. Quelle fissate restano.",
	["Conversation windows dragged close to another window line up with it."] =
		"Le finestre di conversazione trascinate vicino a un'altra finestra si allineano a essa.",
	["Where the messenger was and how large, kept across logins."] =
		"Dove si trovava il messenger e quanto era grande, anche tra un accesso e l'altro.",
	["Past this, the oldest messages go first."] =
		"Oltre questo limite, i messaggi più vecchi vengono rimossi per primi.",
	["Past this, the conversations quiet the longest go first. Pinned ones are kept."] =
		"Oltre questo limite, le conversazioni inattive da più tempo vengono rimosse per prime. Quelle fissate restano.",
	["Sound while the messenger is closed"] = "Suono a messenger chiuso",
	["Sound while the messenger is open"] = "Suono a messenger aperto",
	["For a whisper in a conversation you are not looking at."] =
		"Per un sussurro in una conversazione che non stai guardando.",
	["Sound when someone says your name"] = "Suono quando qualcuno dice il tuo nome",
	["Comes before all the others, in group chats and channels too."] =
		"Ha la precedenza su tutti gli altri, anche nelle chat di gruppo e nei canali.",
	["Sound when a conversation window opens"] = "Suono all'apertura di una finestra di conversazione",
	["One sound per conversation in this time, however many messages arrive."] =
		"Un suono per conversazione in questo intervallo, per quanti messaggi arrivino.",
	["Custom sound file"] = "File audio personale",
	["Played by every sound set to Custom file. For example:"] =
		"Usato da ogni suono impostato su «File personale». Per esempio:",
	["A small card for a whisper you cannot see right now."] =
		"Un piccolo riquadro per un sussurro che ora non vedi.",
	["A card that stands for several messages says how many, as in (3)."] =
		"Un riquadro che raccoglie più messaggi dice quanti sono, ad esempio (3).",
	["Elsewhere"] = "Altrove",
	["The unread count on the minimap button."] =
		"Il numero di messaggi non letti sul pulsante della minimappa.",
	["When a whisper arrives while the game is in the background."] =
		"Quando arriva un sussurro mentre il gioco è in secondo piano.",
	["Open when you send a whisper"] = "Apri quando invii un sussurro",
	["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."] =
		"Un sussurro inviato dalla chat normale, da una macro o da un altro addon apre qui la sua conversazione. Spento: viene comunque salvato nella cronologia.",
	["Window layer"] = "Livello della finestra",
	["Above the game's windows"] = "Sopra le finestre del gioco",
	["Level with the game's windows"] = "Allo stesso livello delle finestre del gioco",
	["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."] =
		"Allo stesso livello, una borsa o la scheda del personaggio aperte dopo coprono il messenger finché non ci fai clic.",
	["Choose a picture..."] = "Scegli un'immagine…",
	["Change picture..."] = "Cambia immagine…",
	["Remove picture"] = "Rimuovi immagine",
	["Choose a picture"] = "Scegli un'immagine",
	["For %s. Only you see it."] = "Per %s. La vedi solo tu.",
	["This client has no icons to choose from."] = "Questo client non ha icone da scegliere.",
	["Use the default picture"] = "Usa l'immagine predefinita",
	["Group chats and channels"] = "Chat di gruppo e canali",
	["With other WhatTheWhisper users"] = "Con altri utenti di WhatTheWhisper",
	["Stop zone alerts"] = "Basta avvisi di zona",
	["Tell me when they change zone"] = "Avvisami quando cambia zona",
	["%s is now in %s."] = "%s ora è in %s.",
	["Has WhatTheWhisper"] = "Ha WhatTheWhisper",
	["Message request"] = "Richiesta di messaggio",
	["Accept"] = "Accetta",
	["Whisper %s"] = "Sussurra a %s",
	["Block %s..."] = "Blocca %s…",
	["Channel spam"] = "Spam nei canali",
	["Hide channel spam"] = "Nascondi lo spam nei canali",
	["In the messenger and the game's chat"] = "Nel messenger e nella chat del gioco",
	["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."] =
		"Solo Commercio, Generale e altri canali. Sussurri e chat di gilda, gruppo e incursione non vengono mai toccati, e nelle Mitiche+, negli scontri con i boss e nel PvP non viene nascosto nulla dalla chat del gioco.",
	["Sales and boosting"] = "Vendite e boost",
	["Boosts, carries, gold and cheap services."] = "Boost, carry, oro e servizi a basso prezzo.",
	["Guild recruitment"] = "Reclutamento gilde",
	["Guilds and communities looking for members."] = "Gilde e community che cercano membri.",
	["WTS, WTB and LFW"] = "WTS, WTB e LFW",
	["Every buy and sell line. Trade chat is mostly these, so this one is off by default."] =
		"Ogni riga di compravendita. La chat Commercio è fatta quasi solo di queste, quindi è spenta di base.",
	["Link spam"] = "Spam di link",
	["Lines made of four or more links, and the joke links that go round."] =
		"Righe fatte di quattro o più link, e i link scherzosi che girano.",
	["Also hide channel lines containing"] = "Nascondi anche le righe di canale che contengono",
	["Words or phrases, separated by commas."] = "Parole o frasi, separate da virgole.",
	["Group chats"] = "Chat di gruppo",
	["Channels"] = "Canali",
	["Channel"] = "Canale",
	["Group chat"] = "Chat di gruppo",
	["Party"] = "Gruppo",
	["Raid"] = "Incursione",
	["Instance"] = "Istanza",
	["Officer"] = "Ufficiali",
	["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."] =
		"Chat di gruppo, incursione, istanza, gilda e ufficiali come conversazioni a sé. Restano anche nella chat del gioco e suonano solo quando qualcuno dice il tuo nome.",
	["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."] =
		"Commercio, Generale, CercaGruppo e i tuoi canali come conversazioni. Contano come non letti solo quando qualcuno dice il tuo nome.",
	["typing..."] = "sta scrivendo…",
	["Seen"] = "Visto",
	["React"] = "Reagisci",
	["Remove reaction"] = "Rimuovi reazione",
	["Okay"] = true,
	["Love"] = "Adoro",
	["Haha"] = true,
	["Wow"] = true,
	["Sad"] = "Triste",
	["Fire"] = "Fuoco",
	["Talk to WhatTheWhisper on the other end"] = "Parla con WhatTheWhisper dall'altra parte",
	["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."] =
		"Reazioni, «sta scrivendo» e «Visto» con chi usa anche questo addon. Mai inviato a nessun altro.",
	["Typing indicator"] = "Indicatore di scrittura",
	["Show when they are typing, and let them see when you are."] =
		"Mostra quando stanno scrivendo e fai vedere quando scrivi tu.",
	["Read receipts"] = "Conferme di lettura",
	["Show Seen under your message, and let them see when you have read theirs."] =
		"Mostra «Visto» sotto il tuo messaggio e fai vedere quando hai letto i loro.",
	["Reply"] = "Rispondi",
	["Cancel reply"] = "Annulla risposta",
	["Requests"] = "Richieste",
	["Request"] = "Richiesta",
	["Accept request"] = "Accetta richiesta",
	["Blocked"] = "Bloccato",
	["Unblock"] = "Sblocca",
	["Block..."] = "Blocca…",
	["Block for a day"] = "Blocca per un giorno",
	["Block for a week"] = "Blocca per una settimana",
	["Block for good"] = "Blocca per sempre",
	["Message requests"] = "Richieste di messaggio",
	["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."] =
		"Il primo sussurro di uno sconosciuto attende in silenzio in Richieste finché non lo accetti o rispondi. Amici, compagni di gilda e amici Battle.net non vengono mai trattenuti.",
	["Blocked players"] = "Giocatori bloccati",
	["Unblock everyone"] = "Sblocca tutti",
	["Stop online alerts"] = "Basta avvisi di connessione",
	["Tell me when they come online"] = "Avvisami quando si connette",
	["%s is now online."] = "%s ora è in linea.",
	["Zone in the list"] = "Zona nella lista",
	["Where friends and guildmates are, beside their name."] =
		"Dove si trovano amici e compagni di gilda, accanto al loro nome.",
	["Note"] = "Nota",
	["Add a note"] = "Aggiungi una nota",
	["Edit note"] = "Modifica nota",
	["Remove note"] = "Rimuovi nota",
	["Only you can see this"] = "Lo vedi solo tu",
	["Attach to the minimap"] = "Aggancia alla minimappa",
	["Place anywhere on screen"] = "Posiziona ovunque sullo schermo",
	["Button position"] = "Posizione del pulsante",
	["On the minimap"] = "Sulla minimappa",
	["Anywhere on screen"] = "Ovunque sullo schermo",
	["Drag the button to move it. Off the minimap it can go anywhere."] =
		"Trascina il pulsante per spostarlo. Staccato dalla minimappa può andare ovunque.",
	["WhatTheWhisper is still loading. Try again in a moment."] =
		"WhatTheWhisper si sta ancora caricando. Riprova tra un attimo.",
	["Done"] = "Fatto",
	["Select several"] = "Seleziona più",
	["Select all"] = "Seleziona tutto",
	["Select none"] = "Deseleziona tutto",
	["Delete (%d)"] = "Elimina (%d)",
	["Delete %d conversations?"] = "Eliminare %d conversazioni?",
	["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."] =
		"Verranno rimosse %d conversazioni e i loro %d messaggi salvati. I soprannomi restano. Non si può annullare.",
	["Jump to latest"] = "Vai al più recente",
	["New messages"] = "Nuovi messaggi",
	["Save as quick reply"] = "Salva come risposta rapida",
	["Saved as a quick reply."] = "Salvato come risposta rapida.",
	["That is already one of your quick replies."] = "È già una delle tue risposte rapide.",
	["Your quick replies are full. Remove one first."] =
		"Le tue risposte rapide sono piene. Rimuovine prima una.",
	["Delete message"] = "Elimina messaggio",
	["The message is removed from your history. It is not removed for %s."] =
		"Il messaggio viene rimosso dalla tua cronologia. Per %s non viene rimosso.",
	["Nicknames"] = "Soprannomi",
	["After the name"] = "Dopo il nome",
	["Before the name"] = "Prima del nome",
	["Instead of the name"] = "Al posto del nome",
	["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."] =
		"Come la lista e l'intestazione della conversazione mostrano un soprannome che hai dato. Con «Al posto del nome», passando sopra la sua immagine nell'intestazione si vede comunque chi è.",
	["Battle.net friend"] = "Amico Battle.net",
})
