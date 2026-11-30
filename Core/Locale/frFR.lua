-- WhatTheWhisper -- Français.
--
-- `true` means "the same as the English", written out on purpose: a product
-- name or a format name is not translated, and saying so here is the
-- difference between "we decided" and "somebody forgot the line".

local _, ns = ...

ns.RegisterLocale("frFR", {
	-- Fenêtre
	["WhatTheWhisper"] = true,
	["Conversations"] = "Conversations",
	["Search conversations"] = "Rechercher une conversation",
	["Search messages"] = "Rechercher un message",
	["Character details"] = "Détails du personnage",
	["Class, level, guild, zone and realm under the header."] =
		"Classe, niveau, guilde, zone et royaume sous l'en-tête.",
	["Class"] = "Classe",
	["Race"] = "Race",
	["Guild"] = "Guilde",
	["Zone"] = "Zone",
	["Realm"] = "Royaume",
	["BattleTag"] = true,
	["Character"] = "Personnage",
	["not known"] = "inconnu",
	["New conversation"] = "Nouvelle conversation",
	["Settings"] = "Réglages",
	["All windows"] = "Toutes les fenêtres",
	["Show every open conversation window side by side."] =
		"Affiche côte à côte toutes les fenêtres de conversation ouvertes.",
	["Click a window to go to it, or press Escape"] =
		"Cliquez sur une fenêtre pour y aller, ou appuyez sur Échap",
	["Minimize"] = "Réduire",
	["Close"] = "Fermer",
	["Maximize"] = "Agrandir",
	["Restore"] = "Restaurer",
	["Pop out"] = "Détacher",
	["Dock"] = "Rattacher",
	["Pin"] = "Épingler",
	["Unpin"] = "Désépingler",
	["Back"] = "Retour",

	-- Rédaction
	["Message %s..."] = "Message à %s...",
	["Type a message..."] = "Écrivez un message...",
	["Send"] = "Envoyer",
	["Emoji"] = "Émoji",
	["%d characters over the limit"] = "%d caractères de trop",
	["Will be sent as %d messages"] = "Sera envoyé en %d messages",

	-- États
	["Today"] = "Aujourd'hui",
	["Yesterday"] = "Hier",
	["Online"] = "En ligne",
	["Offline"] = "Hors ligne",
	["Away"] = "Absent",
	["Busy"] = "Occupé",
	["Muted"] = "Silencieux",
	["Pinned"] = "Épinglé",
	["You"] = "Vous",
	["Delivered"] = "Remis",
	["Sending"] = "Envoi",
	["Not delivered"] = "Non remis",
	["%s is not online"] = "%s n'est pas en ligne",
	["There is no character named %s."] = "Aucun personnage nommé %s.",
	["Character names are 2 to 12 letters, with no spaces, numbers or punctuation."] =
		"Un nom de personnage fait 2 à 12 lettres, sans espace, chiffre ni ponctuation.",
	["That realm name is not valid."] = "Ce nom de royaume n'est pas valide.",
	["A BattleTag looks like Name#1234."] = "Un BattleTag ressemble à Nom#1234.",
	["%d new messages"] = "%d nouveaux messages",
	["1 new message"] = "1 nouveau message",
	["Level %d"] = "Niveau %d",
	["Battle.net"] = true,

	-- États vides
	["No conversations yet"] = "Aucune conversation",
	["Whisper someone to start a conversation."] =
		"Chuchotez à quelqu'un pour commencer une conversation.",
	["Pick a conversation"] = "Choisissez une conversation",
	["Your whispers are kept here, one thread per player."] =
		"Vos chuchotements sont gardés ici, un fil par joueur.",
	["No matches"] = "Aucun résultat",
	["Try a different name or word."] = "Essayez un autre nom ou un autre mot.",
	["Start the conversation"] = "Lancez la conversation",
	["Say hi to %s."] = "Dites bonjour à %s.",
	["History is off"] = "Historique désactivé",
	["Enable it in Settings > History to keep messages."] =
		"Activez-le dans Réglages > Historique pour conserver les messages.",
	["Nothing to show"] = "Rien à afficher",

	-- Menu contextuel
	["Whisper"] = "Chuchoter",
	["Invite to group"] = "Inviter dans le groupe",
	["Add friend"] = "Ajouter en ami",
	["Ignore"] = "Ignorer",
	["Copy name"] = "Copier le nom",
	["Copy message"] = "Copier le message",
	["Copy conversation"] = "Copier la conversation",
	["Export conversation"] = "Exporter la conversation",
	["Clear history"] = "Effacer l'historique",
	["Mute conversation"] = "Mettre en sourdine",
	["Unmute conversation"] = "Réactiver le son",
	["Pin conversation"] = "Épingler la conversation",
	["Unpin conversation"] = "Désépingler la conversation",
	["Close conversation"] = "Fermer la conversation",
	["Look up"] = "Rechercher",
	["Mark as read"] = "Marquer comme lu",
	["Mark as unread"] = "Marquer comme non lu",
	["Copy URL"] = "Copier le lien",
	["Open in copy box"] = "Ouvrir dans la boîte de copie",

	-- Dialogues
	["Copy"] = "Copier",
	["Press Ctrl+C to copy, then Esc to close."] =
		"Ctrl+C pour copier, puis Échap pour fermer.",
	["Press Ctrl+C to copy, or save it to a file."] =
		"Ctrl+C pour copier, ou enregistrez dans un fichier.",
	["Save to file"] = "Enregistrer dans un fichier",
	["Saved. It is in %s after your next reload or logout."] =
		"Enregistré. Le fichier sera dans %s après votre prochain rechargement ou déconnexion.",
	["That conversation is too large to save."] =
		"Cette conversation est trop volumineuse pour être enregistrée.",
	["There was nothing to save."] = "Il n'y avait rien à enregistrer.",
	["Export"] = "Exporter",
	["Plain text"] = "Texte brut",
	["BBCode"] = true,
	["Markdown"] = true,
	["CSV"] = true,
	["Clear this conversation?"] = "Effacer cette conversation ?",
	["Clear all history?"] = "Effacer tout l'historique ?",
	["This removes %d stored messages. It cannot be undone."] =
		"Cela supprime %d messages enregistrés. C'est irréversible.",
	["This removes every stored message in %d conversations. It cannot be undone."] =
		"Cela supprime tous les messages enregistrés de %d conversations. C'est irréversible.",
	["Cancel"] = "Annuler",
	["Confirm"] = "Confirmer",
	["Delete"] = "Supprimer",
	["That kind of link only opens from the game's own chat window."] = "Ce type de lien ne s'ouvre que depuis la fenêtre de discussion du jeu.",
	["Size"] = "Taille",
	["Interface scale"] = "Échelle de l'interface",
	["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."] = "Agrandit ou réduit toutes les fenêtres de l'addon, texte compris. Pour une seule fenêtre, tirez son coin.",
	["Automatic (Manrope)"] = "Automatique (Manrope)",
	["Quick replies"] = "Réponses rapides",
	["On my way"] = "J'arrive",
	["One moment, please"] = "Un instant, s'il vous plaît",
	["Thank you!"] = "Merci !",
	["Sorry, I am busy right now"] = "Désolé, je suis occupé",
	["Edit quick replies..."] = "Modifier les réponses rapides...",
	["Lines you send often. Choosing one puts it in the message box, ready to change. Leave a field empty to not use it."] = "Des phrases que vous envoyez souvent. Un clic la place dans la zone de message, prête à être modifiée. Un champ vide n'est pas utilisé.",
	["Restore the starters"] = "Rétablir les modèles",
	["Lines you send often, one click away in the message box."] = "Des phrases souvent envoyées, à un clic dans la zone de message.",
	["Edit"] = "Modifier",
	["Delete conversation"] = "Supprimer la conversation",
	["Delete this conversation?"] = "Supprimer cette conversation ?",
	["This removes the conversation with %s and its %d stored messages. It cannot be undone."] = "Cela supprime la conversation avec %s et ses %d messages enregistrés. Action irréversible.",
	["Delete all conversations"] = "Supprimer toutes les conversations",
	["Delete all conversations?"] = "Supprimer toutes les conversations ?",
	["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."] = "Cela supprime les %d conversations et tous les messages enregistrés. Les surnoms sont conservés. Action irréversible.",

	-- Catégories de réglages
	["General"] = "Général",
	["Appearance"] = "Apparence",
	["Messages"] = "Messages",
	["History"] = "Historique",
	["Sounds"] = "Sons",
	["Notifications"] = "Notifications",
	["Animations"] = "Animations",
	["Tabs"] = "Onglets",
	["Windows"] = "Fenêtres",
	["Combat"] = "Combat",
	["Links"] = "Liens",
	["Emoticons"] = "Émoticônes",
	["Advanced"] = "Avancé",
	["Search settings"] = "Rechercher un réglage",
	["No settings match your search"] = "Aucun réglage ne correspond",
	["Try a shorter word, or clear the search."] =
		"Essayez un mot plus court, ou effacez la recherche.",
	["Nothing here yet"] = "Rien ici pour l'instant",

	-- Réglages : général
	["Enable WhatTheWhisper"] = "Activer WhatTheWhisper",
	["Route whispers into the messenger instead of the default chat frame."] =
		"Dirige les chuchotements vers la messagerie plutôt que vers la fenêtre de discussion.",
	["Open on new whisper"] = "Ouvrir à la réception",
	["Show the messenger automatically when someone whispers you."] =
		"Affiche la messagerie dès que quelqu'un vous chuchote.",
	["Auto-switch to new conversations"] = "Basculer vers les nouvelles conversations",
		"Quitter ce que vous êtes en train de lire est désactivé par défaut.",
	["Minimap button"] = "Bouton de minicarte",
	["Show a button on the minimap to toggle the messenger."] =
		"Affiche un bouton sur la minicarte pour ouvrir la messagerie.",
	["Keep messenger open in combat"] = "Garder la messagerie ouverte en combat",

	-- Réglages : apparence
	["Skin"] = "Thème",
	["Font"] = "Police",
	["Font size"] = "Taille de police",
	["Background opacity"] = "Opacité du fond",
	["Corner radius"] = "Arrondi des coins",
	["Density"] = "Densité",
	["Comfortable"] = "Confortable",
	["Compact"] = "Compacte",
	["Sidebar width"] = "Largeur du panneau",
	["Use class colours"] = "Couleurs de classe",
	["Show timestamps"] = "Afficher l'heure",
	["24 hour"] = "24 heures",
	["12 hour"] = "12 heures",
	["Show avatars"] = "Afficher les avatars",
	["Avatar style"] = "Style d'avatar",
	["Automatic"] = "Automatique",
	["The game's chat font"] = "Police du chat du jeu",
	["Class icon"] = "Icône de classe",
	["Initials"] = "Initiales",
	["Chat bubbles"] = "Bulles de discussion",
	["Group messages"] = "Grouper les messages",
	["Collapse consecutive messages from the same player."] =
		"Regroupe les messages consécutifs d'un même joueur.",
	["Show date separators"] = "Séparateurs de date",
	["Bubble opacity"] = "Opacité des bulles",
	["Message spacing"] = "Espacement des messages",

	-- Réglages : disposition
	["Layout"] = "Disposition",
	["Sidebar"] = "Panneau latéral",
	["Tabbed"] = "Onglets",
	["Hybrid"] = "Hybride",
	["Close tabs after"] = "Fermer les onglets après",
	["Never"] = "Jamais",
	["%d minutes"] = "%d minutes",
	["Blink unread tabs"] = "Faire clignoter les onglets non lus",
	["Open a tab for every conversation"] = "Un onglet par conversation",
	["Snap windows together"] = "Aimanter les fenêtres",
	["Lock window position"] = "Verrouiller la position",
	["Remember window positions"] = "Mémoriser les positions",

	-- Réglages : historique
	["Keep history"] = "Conserver l'historique",
	["Disabled"] = "Désactivé",
	["This session"] = "Cette session",
	["1 day"] = "1 jour",
	["7 days"] = "7 jours",
	["30 days"] = "30 jours",
	["Unlimited"] = "Illimité",
	["Max messages per conversation"] = "Messages max par conversation",
	["Max conversations"] = "Conversations max",
	["Stored messages: %d in %d conversations"] =
		"Messages enregistrés : %d dans %d conversations",
	["Estimated size: %s"] = "Taille estimée : %s",
	["Clear all history"] = "Effacer tout l'historique",

	-- Réglages : sons
	["Sound for friends and guild"] = "Son pour les amis et la guilde",
	["Same as other whispers"] = "Comme les autres chuchotements",
	["Friends, guildmates and Battle.net friends."] = "Amis, membres de la guilde et amis Battle.net.",
	["%d unread"] = "%d non lu(s)",
	["No new messages"] = "Aucun nouveau message",
	["Repeat sound cooldown"] = "Délai entre deux sons",
	["%d seconds"] = "%d secondes",
	["Do not disturb"] = "Ne pas déranger",
	["Silence everything until you turn this off."] =
		"Coupe tout jusqu'à ce que vous désactiviez ceci.",
	["Mute in combat"] = "Muet en combat",
	["Mute in dungeons"] = "Muet en donjon",
	["Mute in raids"] = "Muet en raid",
	["Mute in arenas"] = "Muet en arène",
	["Mute in battlegrounds"] = "Muet en champ de bataille",
	["None"] = "Aucun",
	["Custom file"] = "Fichier personnalisé",

	-- Réglages : notifications
	["Show toast notifications"] = "Afficher les notifications",
	["Toast position"] = "Position des notifications",
	["Not spam"] = "Pas du spam",
	["Mark as spam"] = "Marquer comme spam",
	["Filtered"] = "Filtré",
	["Spam filter"] = "Filtre anti-spam",
	["Filter whispers containing"] = "Filtrer les chuchotements contenant",
	["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] = "Mots ou expressions, séparés par des virgules. Seuls les inconnus sont filtrés, jamais les amis, les membres de la guilde ni ceux à qui vous avez écrit. Les chuchotements filtrés sont gardés, en silence, en bas de la liste.",
	["Also in dungeons, raids and PvP"] = "Aussi en donjon, en raid et en JcJ",
	["Off: inside an instance a whisper only shows a card and plays its sound."] = "Désactivé : dans une instance, un chuchotement affiche seulement la notification et joue son son.",
	["Invite to guild"] = "Inviter dans la guilde",
	["Hello! This is a test."] = "Salut ! Ceci est un test.",
	["Drag to move"] = "Glisser pour déplacer",
	["Right-click when done."] = "Clic droit pour terminer.",
	["Click to show"] = "Cliquer pour afficher",
	["Report"] = "Signaler",
	["Only whispers from this session can be reported."] = "Seuls les chuchotements de cette session peuvent être signalés.",
	["Right-click %s, then choose Report in the menu."] = "Clic droit sur %s, puis choisissez Signaler dans le menu.",
	["Where you put it"] = "Là où vous l'avez placé",
	["Move notifications"] = "Déplacer les notifications",
	["Drag the sample anywhere on the screen. Right-click it when done."] = "Faites glisser l'exemple n'importe où sur l'écran. Clic droit pour terminer.",
	["Move"] = "Déplacer",
	["Notification size"] = "Taille des notifications",
	["Show a test notification"] = "Afficher une notification de test",
	["Test"] = "Tester",
	["Top right"] = "En haut à droite",
	["Top left"] = "En haut à gauche",
	["Bottom right"] = "En bas à droite",
	["Bottom left"] = "En bas à gauche",
	["Toast duration"] = "Durée des notifications",
	["Flash taskbar icon"] = "Faire clignoter l'icône",
	["Show unread badge"] = "Afficher le compteur",
	["Summarise repeated messages"] = "Résumer les messages répétés",

	-- Réglages : animations
	["Animation level"] = "Niveau d'animation",
	["Off"] = "Désactivé",
	["Reduced"] = "Réduit",
	["Normal"] = "Normal",
	["Fancy"] = "Soigné",
	["Smooth scrolling"] = "Défilement fluide",

	-- Réglages : combat
	["Entering combat"] = "Entrée en combat",
	["Do nothing"] = "Ne rien faire",
	["Fade conversations"] = "Estomper les conversations",
	["Minimize conversations"] = "Réduire les conversations",
	["Hide conversations"] = "Masquer les conversations",
	["Leaving combat"] = "Sortie de combat",
	["Restore previous state"] = "Restaurer l'état précédent",
	["Stay hidden"] = "Rester masqué",
	["Combat fade opacity"] = "Opacité en combat",

	-- Réglages : liens et émoticônes
	["Detect links"] = "Détecter les liens",
	["Highlight links in messages and make them clickable."] =
		"Met les liens en évidence et les rend cliquables.",
	["Link colour"] = "Couleur des liens",
	["Emoticon style"] = "Style d'émoticônes",
	["Text"] = "Texte",
	["Coloured text"] = "Texte coloré",
	["Images"] = "Images",
	["Convert raid target markers"] = "Convertir les symboles de raid",

	-- Réglages : avancé
	["Debug messages"] = "Messages de débogage",
	["Reset everything"] = "Tout réinitialiser",
	["Profile"] = "Profil",
	["Diagnostics"] = "Diagnostics",
	["Client"] = "Client",
	["Reset window positions"] = "Réinitialiser les positions",

	-- Émojis
	["Smileys"] = "Émoticônes",
	["Symbols"] = "Symboles",
	["Markers"] = "Symboles de raid",
	["Recent"] = "Récents",

	-- Notifications
	["%s is offline. Message not delivered."] = "%s est hors ligne. Message non remis.",
	["Message too long, sent as %d parts."] = "Message trop long, envoyé en %d parties.",

	-- Commandes
	["Commands:"] = "Commandes :",
	["/wtw - toggle the messenger"] = "/wtw - ouvre ou ferme la messagerie",
	["Right-click for the list"] = "Clic droit pour la liste",
	["Mark all as read"] = "Tout marquer comme lu",
	["Hide minimap button"] = "Masquer le bouton de minicarte",
	["/wtw config - open settings"] = "/wtw config - ouvre les réglages",
	["/wtw <name> - open a conversation"] = "/wtw <nom> - ouvre une conversation",
	["/wtw clear - clear all history"] = "/wtw clear - efface tout l'historique",
	["/wtw diag - print client diagnostics"] = "/wtw diag - affiche les diagnostics",

	-- Réglages ajoutés par le schéma
	["Drop shadows"] = "Ombres portées",
	["Square"] = "Carré",
	["Round"] = "Arrondi",
	["Always"] = "Toujours",
	["Timestamp on hover"] = "Heure au survol",
	["Maximum toasts"] = "Notifications maximum",
	["Show delivery state"] = "Afficher l'état de remise",
	["Show whether the server accepted each message you send."] =
		"Indique si le serveur a accepté chacun de vos messages.",
	["Mark read when focused"] = "Marquer comme lu à l'ouverture",
	["Reset all settings?"] = "Réinitialiser tous les réglages ?",
	["Every option goes back to its default. Message history is not touched."] =
		"Chaque option revient à sa valeur par défaut. L'historique n'est pas touché.",
	["Reset"] = "Réinitialiser",
	["Enter a character name"] = "Entrez un nom de personnage",
	["Name"] = "Nom",
	["Open"] = "Ouvrir",
	["Whisper a player"] = "Chuchoter à un joueur",
	["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."] =
		"Des erreurs répétées se sont produites : les chuchotements réapparaissent dans la fenêtre de discussion. /wtw debug pour les détails.",
	["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."] =
		"Ici, les chuchotements ne peuvent pas être lus par les addons : ils sont affichés dans la fenêtre de discussion.",
	["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."] =
		"Les chuchotements ne sont pas encore lisibles par les addons ici. Ils sont dans la fenêtre de discussion et apparaîtront ici à votre sortie.",
	["Whispers cannot be sent from here. Use the game's own chat box."] =
		"Impossible d'envoyer des chuchotements d'ici. Utilisez la fenêtre de discussion du jeu.",
	["Keep whispers in the chat frame"] =
		"Garder les chuchotements dans la fenêtre de discussion",
	["Show hidden message"] =
		"Afficher le message masqué",
	["Save"] =
		"Enregistrer",
	["Shown instead of their name, here only"] =
		"Affiché à la place de leur nom, ici seulement",
	["Nickname"] =
		"Surnom",
	["Remove nickname"] =
		"Retirer le surnom",
	["Change nickname"] =
		"Changer le surnom",
	["Add a nickname"] =
		"Donner un surnom",
	["Message hidden by the game's chat filter."] =
		"Message masqué par le filtre de discussion du jeu.",
	["Your game gives every whisper its own chat tab, beside this window."] =
		"Votre jeu donne à chaque chuchotement son propre onglet de discussion, à côté de cette fenêtre.",
	["The game opens its own whisper windows"] =
		"Le jeu ouvre ses propres fenêtres de chuchotement",
	["Debug logging on."] = "Journalisation activée.",
	["Debug logging off."] = "Journalisation désactivée.",
	["/wtw show / hide - open or close the messenger"] =
		"/wtw show / hide - ouvre ou ferme la messagerie",
	["/wtw debug - toggle developer logging"] = "/wtw debug - active la journalisation",
	["/wtw reset - restore default settings"] = "/wtw reset - restaure les réglages par défaut",
	["WhatTheWhisper is ready. Type /wtw to open it."] =
		"WhatTheWhisper est prêt. Tapez /wtw pour l'ouvrir.",
	["Theme"] = "Thème",
	["Language"] = "Langue",
	["Independent of the game's own language."] = "Indépendant de la langue du jeu.",
	["Languages this game client has no font for are not listed."] =
		"Les langues pour lesquelles ce client de jeu n'a pas de police ne sont pas listées.",
	["Typography"] = "Typographie",
	["Show chat bubbles"] = "Afficher les bulles",
	["Mode"] = "Mode",
	["Nothing logged yet."] = "Rien dans le journal.",
	["/wtw debug log - show the last few entries"] =
		"/wtw debug log - affiche les dernières entrées",
	["Open when you start a whisper"] = "Ouvrir quand vous commencez un chuchotement",
	["Typing /w in the default chat box opens that conversation here."] =
		"Taper /w dans la fenêtre de discussion ouvre la conversation ici.",
	["A character here has a first and a second name, both letters only."] = "Ici, un personnage a un prénom et un nom, tous deux uniquement en lettres.",
	["There are no public profile sites for this version of the game yet."] = "Il n'existe pas encore de sites de profils publics pour cette version du jeu.",
	["The profile sites do not cover this region."] = "Les sites de profils ne couvrent pas cette région.",
	["This realm's name cannot be turned into a web address here."] = "Le nom de ce royaume ne peut pas être transformé ici en adresse web.",
	["Click an address, then press Ctrl+C to copy it."] = "Cliquez sur une adresse, puis appuyez sur Ctrl+C pour la copier.",
	["Remove friend"] = "Retirer des amis",
	["Unignore"] = "Ne plus ignorer",
	["Show whispers"] = "Afficher les chuchotements",
	["Messenger only"] = "Messagerie uniquement",
	["Messenger and chat"] = "Messagerie et discussion",
	["For whispers you receive and whispers you send. Nothing is lost either way."] = "Pour les chuchotements reçus comme envoyés. Rien n'est perdu dans les deux cas.",
	["New whispers open"] = "Les nouveaux chuchotements s'ouvrent",
	["In the messenger"] = "Dans la messagerie",
	["In their own window"] = "Dans leur propre fenêtre",
	["Sent"] = "Envoyé",
	["Send again"] = "Renvoyer",
	["aka"] = "alias",
	["Could not add %s as a friend. Type /friend %s in the chat box instead."] =
		"Impossible d'ajouter %s en ami. Tapez plutôt /friend %s dans le chat.",
	["%s is offline, or no character has that name."] =
		"%s est hors ligne, ou aucun personnage ne porte ce nom.",
	["More"] = "Plus",
	["Next match"] = "Résultat suivant",
	["Previous match"] = "Résultat précédent",
	["Also close the game's whisper tab"] = "Fermer aussi l'onglet de chuchotement du jeu",
	["Closing a conversation here also closes the game's own chat tab for that person."] =
		"Fermer une conversation ici ferme aussi l'onglet de discussion du jeu pour cette personne.",
	["Opening the messenger"] = "Ouverture de la messagerie",
	["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."] =
		"Quand la messagerie est ouverte, un nouveau chuchotement vous amène à sa conversation. Désactivé : il attend dans la liste.",
	["Names"] = "Noms",
	["Automatic: only for players from another realm."] =
		"Automatique : seulement pour les joueurs d'un autre royaume.",
	["Whispers"] = "Chuchotements",
	["Conversation list"] = "Liste des conversations",
	["How tall each row in the list is."] = "La hauteur de chaque ligne de la liste.",
	["Time and date"] = "Heure et date",
	["Pointing at a message still shows when it was sent."] =
		"Survoler un message indique toujours quand il a été envoyé.",
	["Clock"] = "Horloge",
	["Date format"] = "Format de date",
	["For the date lines in a conversation and older entries in the list."] =
		"Pour les lignes de date d'une conversation et les entrées plus anciennes de la liste.",
	["Read and delivered"] = "Lu et distribué",
	["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."] =
		"Ouvrir une conversation la marque comme lue. Désactivé : elle reste non lue jusqu'à ce que vous la marquiez.",
	["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."] =
		"Panneau latéral : toutes les conversations dans une liste. Onglets : un onglet par conversation ouverte. Hybride : les deux.",
	["Off: only conversations you open yourself get a tab."] =
		"Désactivé : seules les conversations que vous ouvrez vous-même ont un onglet.",
	["Read tabs nobody has written in for that long. Pinned ones stay."] =
		"Les onglets lus où personne n'a écrit depuis ce délai. Les épinglés restent.",
	["Conversation windows dragged close to another window line up with it."] =
		"Les fenêtres de conversation déplacées près d'une autre fenêtre s'alignent dessus.",
	["Where the messenger was and how large, kept across logins."] =
		"La position et la taille de la messagerie, conservées d'une session à l'autre.",
	["Past this, the oldest messages go first."] = "Au-delà, les messages les plus anciens partent en premier.",
	["Past this, the conversations quiet the longest go first. Pinned ones are kept."] =
		"Au-delà, les conversations silencieuses depuis le plus longtemps partent en premier. Les épinglées sont gardées.",
	["Sound while the messenger is closed"] = "Son quand la messagerie est fermée",
	["Sound while the messenger is open"] = "Son quand la messagerie est ouverte",
	["For a whisper in a conversation you are not looking at."] =
		"Pour un chuchotement dans une conversation que vous ne regardez pas.",
	["Sound when someone says your name"] = "Son quand quelqu'un dit votre nom",
	["Comes before all the others, in group chats and channels too."] =
		"Passe avant tous les autres, aussi dans les discussions de groupe et les canaux.",
	["Sound when a conversation window opens"] = "Son à l'ouverture d'une fenêtre de conversation",
	["One sound per conversation in this time, however many messages arrive."] =
		"Un son par conversation pendant ce délai, quel que soit le nombre de messages.",
	["Custom sound file"] = "Fichier son personnalisé",
	["Played by every sound set to Custom file. For example:"] =
		"Joué par chaque son réglé sur « Fichier personnalisé ». Par exemple :",
	["A small card for a whisper you cannot see right now."] =
		"Une petite carte pour un chuchotement que vous ne voyez pas en ce moment.",
	["A card that stands for several messages says how many, as in (3)."] =
		"Une carte qui regroupe plusieurs messages en indique le nombre, par exemple (3).",
	["Elsewhere"] = "Ailleurs",
	["The unread count on the minimap button."] = "Le nombre de messages non lus sur le bouton de la minicarte.",
	["When a whisper arrives while the game is in the background."] =
		"Quand un chuchotement arrive alors que le jeu est en arrière-plan.",
	["Open when you send a whisper"] = "Ouvrir quand vous envoyez un chuchotement",
	["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."] =
		"Un chuchotement envoyé depuis le chat normal, une macro ou un autre addon ouvre ici sa conversation. Désactivé : il est quand même enregistré dans l'historique.",
	["Window layer"] = "Niveau de la fenêtre",
	["Above the game's windows"] = "Au-dessus des fenêtres du jeu",
	["Level with the game's windows"] = "Au même niveau que les fenêtres du jeu",
	["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."] =
		"Au même niveau, un sac ou la fiche de personnage ouverts ensuite recouvrent la messagerie jusqu'à ce que vous cliquiez dessus.",
	["Choose a picture..."] = "Choisir une image…",
	["Change picture..."] = "Changer l'image…",
	["Remove picture"] = "Retirer l'image",
	["Choose a picture"] = "Choisir une image",
	["For %s. Only you see it."] = "Pour %s. Vous seul la voyez.",
	["This client has no icons to choose from."] = "Ce client ne propose aucune icône.",
	["Use the default picture"] = "Utiliser l'image par défaut",
	["Group chats and channels"] = "Discussions de groupe et canaux",
	["With other WhatTheWhisper users"] = "Avec d'autres utilisateurs de WhatTheWhisper",
	["Stop zone alerts"] = "Ne plus signaler les changements de zone",
	["Tell me when they change zone"] = "Me prévenir quand il change de zone",
	["%s is now in %s."] = "%s est maintenant dans la zone %s.",
	["Has WhatTheWhisper"] = "A WhatTheWhisper",
	["Message request"] = "Demande de message",
	["Accept"] = "Accepter",
	["Whisper %s"] = "Chuchoter à %s",
	["Block %s..."] = "Bloquer %s…",
	["Channel spam"] = "Spam des canaux",
	["Hide channel spam"] = "Masquer le spam des canaux",
	["In the messenger and the game's chat"] = "Dans la messagerie et le chat du jeu",
	["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."] =
		"Uniquement Commerce, Général et les autres canaux. Les chuchotements et les discussions de guilde, de groupe et de raid ne sont jamais touchés, et en Mythique+, en combat de boss et en JcJ rien n'est masqué dans le chat du jeu.",
	["Sales and boosting"] = "Ventes et boosts",
	["Boosts, carries, gold and cheap services."] = "Boosts, carries, or et services bon marché.",
	["Guild recruitment"] = "Recrutement de guilde",
	["Guilds and communities looking for members."] = "Guildes et communautés qui cherchent des membres.",
	["WTS, WTB and LFW"] = "WTS, WTB et LFW",
	["Every buy and sell line. Trade chat is mostly these, so this one is off by default."] =
		"Chaque ligne d'achat et de vente. Le canal Commerce n'est presque que ça, donc c'est désactivé par défaut.",
	["Link spam"] = "Spam de liens",
	["Lines made of four or more links, and the joke links that go round."] =
		"Les lignes de quatre liens ou plus, et les liens blagues qui circulent.",
	["Also hide channel lines containing"] = "Masquer aussi les lignes de canal contenant",
	["Words or phrases, separated by commas."] = "Mots ou expressions, séparés par des virgules.",
	["Group chats"] = "Discussions de groupe",
	["Channels"] = "Canaux",
	["Channel"] = "Canal",
	["Group chat"] = "Discussion de groupe",
	["Party"] = "Groupe",
	["Raid"] = "Raid",
	["Instance"] = "Instance",
	["Officer"] = "Officiers",
	["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."] =
		"Les discussions de groupe, raid, instance, guilde et officiers comme conversations à part. Elles restent aussi dans le chat du jeu et ne font un son que si quelqu'un dit votre nom.",
	["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."] =
		"Commerce, Général, RechercheDeGroupe et vos propres canaux comme conversations. Comptés comme non lus seulement si quelqu'un dit votre nom.",
	["typing..."] = "écrit…",
	["Seen"] = "Vu",
	["React"] = "Réagir",
	["Remove reaction"] = "Retirer la réaction",
	["Okay"] = true,
	["Love"] = "J'adore",
	["Haha"] = true,
	["Wow"] = true,
	["Sad"] = "Triste",
	["Fire"] = "Feu",
	["Talk to WhatTheWhisper on the other end"] = "Communiquer avec WhatTheWhisper de l'autre côté",
	["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."] =
		"Réactions, « écrit… » et « Vu » avec les personnes qui utilisent aussi cet addon. Jamais envoyé à quelqu'un d'autre.",
	["Typing indicator"] = "Indicateur d'écriture",
	["Show when they are typing, and let them see when you are."] =
		"Montrer quand ils écrivent, et leur laisser voir quand vous écrivez.",
	["Read receipts"] = "Accusés de lecture",
	["Show Seen under your message, and let them see when you have read theirs."] =
		"Afficher « Vu » sous votre message, et leur laisser voir quand vous avez lu les leurs.",
	["Reply"] = "Répondre",
	["Cancel reply"] = "Annuler la réponse",
	["Requests"] = "Demandes",
	["Request"] = "Demande",
	["Accept request"] = "Accepter la demande",
	["Blocked"] = "Bloqué",
	["Unblock"] = "Débloquer",
	["Block..."] = "Bloquer…",
	["Block for a day"] = "Bloquer un jour",
	["Block for a week"] = "Bloquer une semaine",
	["Block for good"] = "Bloquer définitivement",
	["Message requests"] = "Demandes de message",
	["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."] =
		"Le premier chuchotement d'un inconnu attend en silence dans Demandes jusqu'à ce que vous l'acceptiez ou répondiez. Les amis, membres de guilde et amis Battle.net ne sont jamais retenus.",
	["Blocked players"] = "Joueurs bloqués",
	["Unblock everyone"] = "Débloquer tout le monde",
	["Stop online alerts"] = "Ne plus signaler les connexions",
	["Tell me when they come online"] = "Me prévenir quand il se connecte",
	["%s is now online."] = "%s est maintenant en ligne.",
	["Zone in the list"] = "Zone dans la liste",
	["Where friends and guildmates are, beside their name."] =
		"Où sont vos amis et membres de guilde, à côté de leur nom.",
	["Note"] = "Note",
	["Add a note"] = "Ajouter une note",
	["Edit note"] = "Modifier la note",
	["Remove note"] = "Retirer la note",
	["Only you can see this"] = "Vous seul pouvez voir ceci",
	["Attach to the minimap"] = "Attacher à la minicarte",
	["Place anywhere on screen"] = "Placer n'importe où à l'écran",
	["Button position"] = "Position du bouton",
	["On the minimap"] = "Sur la minicarte",
	["Anywhere on screen"] = "N'importe où à l'écran",
	["Drag the button to move it. Off the minimap it can go anywhere."] =
		"Faites glisser le bouton pour le déplacer. Détaché de la minicarte, il peut aller n'importe où.",
	["WhatTheWhisper is still loading. Try again in a moment."] =
		"WhatTheWhisper est encore en cours de chargement. Réessayez dans un instant.",
	["Done"] = "Terminé",
	["Select several"] = "Sélectionner plusieurs",
	["Select all"] = "Tout sélectionner",
	["Select none"] = "Ne rien sélectionner",
	["Delete (%d)"] = "Supprimer (%d)",
	["Delete %d conversations?"] = "Supprimer %d conversations ?",
	["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."] =
		"Cela supprime %d conversations et leurs %d messages enregistrés. Les surnoms sont conservés. Action irréversible.",
	["Jump to latest"] = "Aller au plus récent",
	["New messages"] = "Nouveaux messages",
	["Save as quick reply"] = "Enregistrer comme réponse rapide",
	["Saved as a quick reply."] = "Enregistré comme réponse rapide.",
	["That is already one of your quick replies."] = "C'est déjà l'une de vos réponses rapides.",
	["Your quick replies are full. Remove one first."] =
		"Vos réponses rapides sont pleines. Retirez-en une d'abord.",
	["Delete message"] = "Supprimer le message",
	["The message is removed from your history. It is not removed for %s."] =
		"Le message est retiré de votre historique. Il n'est pas retiré pour %s.",
	["Nicknames"] = "Surnoms",
	["After the name"] = "Après le nom",
	["Before the name"] = "Avant le nom",
	["Instead of the name"] = "À la place du nom",
	["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."] =
		"Comment la liste et l'en-tête de la conversation affichent un surnom que vous avez donné. Avec « À la place du nom », survoler son image dans l'en-tête indique toujours de qui il s'agit.",
	["Battle.net friend"] = "Ami Battle.net",
})
