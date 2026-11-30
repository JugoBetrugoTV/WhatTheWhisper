-- WhatTheWhisper -- Português (Brasil).
--
-- `true` quer dizer "igual ao inglês", escrito de propósito: o nome de um
-- produto ou de um formato não se traduz, e dizer isso aqui é a diferença entre
-- "nós decidimos" e "alguém esqueceu a linha".

local _, ns = ...

ns.RegisterLocale("ptBR", {
	-- Janela
	["WhatTheWhisper"] = true,
	["Conversations"] = "Conversas",
	["Search conversations"] = "Procurar conversas",
	["Search messages"] = "Procurar mensagens",
	["Character details"] = "Detalhes do personagem",
	["Class, level, guild, zone and realm under the header."] =
		"Classe, nível, guilda, zona e reino abaixo do cabeçalho.",
	["Class"] = "Classe",
	["Race"] = "Raça",
	["Guild"] = "Guilda",
	["Zone"] = "Zona",
	["Realm"] = "Reino",
	["BattleTag"] = true,
	["Character"] = "Personagem",
	["not known"] = "não se sabe",
	["New conversation"] = "Nova conversa",
	["Settings"] = "Configurações",
	["All windows"] = "Todas as janelas",
	["Show every open conversation window side by side."] =
		"Mostra lado a lado todas as janelas de conversa abertas.",
	["Click a window to go to it, or press Escape"] =
		"Clique em uma janela para ir até ela, ou aperte Esc",
	["Minimize"] = "Minimizar",
	["Close"] = "Fechar",
	["Maximize"] = "Maximizar",
	["Restore"] = "Restaurar",
	["Pop out"] = "Destacar",
	["Dock"] = "Encaixar",
	["Pin"] = "Fixar",
	["Unpin"] = "Desafixar",
	["Back"] = "Voltar",

	-- Redação
	["Message %s..."] = "Mensagem para %s...",
	["Type a message..."] = "Escreva uma mensagem...",
	["Send"] = "Enviar",
	["Emoji"] = "Emoji",
	["%d characters over the limit"] = "%d caracteres a mais",
	["Will be sent as %d messages"] = "Será enviado em %d mensagens",

	-- Estado das conversas
	["Today"] = "Hoje",
	["Yesterday"] = "Ontem",
	["Online"] = "Conectado",
	["Offline"] = "Desconectado",
	["Away"] = "Ausente",
	["Busy"] = "Ocupado",
	["Muted"] = "Silenciada",
	["Pinned"] = "Fixada",
	["You"] = "Você",
	["Delivered"] = "Entregue",
	["Sending"] = "Enviando",
	["Not delivered"] = "Não entregue",
	["%s is not online"] = "%s não está conectado",
	["There is no character named %s."] = "Não existe personagem chamado %s.",
	["Character names are 2 to 12 letters, with no spaces, numbers or punctuation."] =
		"Nomes de personagem têm de 2 a 12 letras, sem espaços, números ou pontuação.",
	["That realm name is not valid."] = "Esse nome de reino não é válido.",
	["A BattleTag looks like Name#1234."] = "Uma BattleTag é do tipo Nome#1234.",
	["%d new messages"] = "%d mensagens novas",
	["1 new message"] = "1 mensagem nova",
	["Level %d"] = "Nível %d",
	["Battle.net"] = true,

	-- Estados vazios
	["No conversations yet"] = "Ainda não há conversas",
	["Whisper someone to start a conversation."] =
		"Sussurre para alguém para começar uma conversa.",
	["Pick a conversation"] = "Escolha uma conversa",
	["Your whispers are kept here, one thread per player."] =
		"Seus sussurros ficam aqui, uma conversa por jogador.",
	["No matches"] = "Nenhum resultado",
	["Try a different name or word."] = "Tente outro nome ou outra palavra.",
	["Start the conversation"] = "Comece a conversa",
	["Say hi to %s."] = "Diga oi para %s.",
	["History is off"] = "O histórico está desligado",
	["Enable it in Settings > History to keep messages."] =
		"Ligue em Configurações > Histórico para guardar as mensagens.",
	["Nothing to show"] = "Nada para mostrar",

	-- Menu de contexto
	["Whisper"] = "Sussurrar",
	["Invite to group"] = "Convidar para o grupo",
	["Add friend"] = "Adicionar aos amigos",
	["Ignore"] = "Ignorar",
	["Copy name"] = "Copiar o nome",
	["Copy message"] = "Copiar a mensagem",
	["Copy conversation"] = "Copiar a conversa",
	["Export conversation"] = "Exportar a conversa",
	["Clear history"] = "Apagar o histórico",
	["Mute conversation"] = "Silenciar a conversa",
	["Unmute conversation"] = "Reativar o som da conversa",
	["Pin conversation"] = "Fixar a conversa",
	["Unpin conversation"] = "Desafixar a conversa",
	["Close conversation"] = "Fechar a conversa",
	["Look up"] = "Consultar",
	["Mark as read"] = "Marcar como lida",
	["Mark as unread"] = "Marcar como não lida",
	["Copy URL"] = "Copiar a URL",
	["Open in copy box"] = "Abrir na caixa de cópia",

	-- Caixas de diálogo
	["Copy"] = "Copiar",
	["Press Ctrl+C to copy, then Esc to close."] =
		"Aperte Ctrl+C para copiar e Esc para fechar.",
	["Press Ctrl+C to copy, or save it to a file."] =
		"Aperte Ctrl+C para copiar, ou salve em um arquivo.",
	["Save to file"] = "Salvar em arquivo",
	["Saved. It is in %s after your next reload or logout."] =
		"Salvo. Fica em %s depois do próximo reload ou logout.",
	["That conversation is too large to save."] =
		"Essa conversa é grande demais para salvar.",
	["There was nothing to save."] = "Não havia nada para salvar.",
	["Export"] = "Exportar",
	["Plain text"] = "Texto simples",
	["BBCode"] = true,
	["Markdown"] = true,
	["CSV"] = true,
	["Clear this conversation?"] = "Apagar esta conversa?",
	["Clear all history?"] = "Apagar todo o histórico?",
	["This removes %d stored messages. It cannot be undone."] =
		"Isso remove %d mensagens guardadas. Não dá para desfazer.",
	["This removes every stored message in %d conversations. It cannot be undone."] =
		"Isso remove todas as mensagens guardadas em %d conversas. Não dá para desfazer.",
	["Cancel"] = "Cancelar",
	["Confirm"] = "Confirmar",
	["Delete"] = "Excluir",
	["That kind of link only opens from the game's own chat window."] = "Este tipo de link só abre na janela de chat do jogo.",
	["Size"] = "Tamanho",
	["Interface scale"] = "Escala da interface",
	["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."] = "Aumenta ou diminui todas as janelas do addon, texto incluído. Para mudar só uma, arraste o canto dela.",
	["Automatic (Manrope)"] = "Automática (Manrope)",
	["Quick replies"] = "Respostas rápidas",
	["On my way"] = "Estou a caminho",
	["One moment, please"] = "Um momento, por favor",
	["Thank you!"] = "Obrigado!",
	["Sorry, I am busy right now"] = "Desculpe, estou ocupado agora",
	["Edit quick replies..."] = "Editar respostas rápidas...",
	["Lines you send often. Choosing one puts it in the message box, ready to change. Leave a field empty to not use it."] = "Frases que você envia com frequência. Escolher uma a coloca na caixa de mensagem, pronta para alterar. Um campo vazio não é usado.",
	["Restore the starters"] = "Restaurar as padrão",
	["Lines you send often, one click away in the message box."] = "Frases enviadas com frequência, a um clique na caixa de mensagem.",
	["Edit"] = "Editar",
	["Delete conversation"] = "Excluir conversa",
	["Delete this conversation?"] = "Excluir esta conversa?",
	["This removes the conversation with %s and its %d stored messages. It cannot be undone."] = "Isto exclui a conversa com %s e suas %d mensagens salvas. Não é possível desfazer.",
	["Delete all conversations"] = "Excluir todas as conversas",
	["Delete all conversations?"] = "Excluir todas as conversas?",
	["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."] = "Isto exclui todas as %d conversas e todas as mensagens salvas. Os apelidos são mantidos. Não é possível desfazer.",

	-- Categorias das configurações
	["General"] = "Geral",
	["Appearance"] = "Aparência",
	["Messages"] = "Mensagens",
	["History"] = "Histórico",
	["Sounds"] = "Sons",
	["Notifications"] = "Notificações",
	["Animations"] = "Animações",
	["Tabs"] = "Abas",
	["Windows"] = "Janelas",
	["Combat"] = "Combate",
	["Links"] = "Links",
	["Emoticons"] = "Emoticons",
	["Advanced"] = "Avançado",
	["Search settings"] = "Procurar nas configurações",
	["No settings match your search"] = "Nenhuma configuração corresponde à busca",
	["Try a shorter word, or clear the search."] =
		"Tente uma palavra mais curta, ou limpe a busca.",
	["Nothing here yet"] = "Ainda não há nada aqui",

	-- Configurações: geral
	["Enable WhatTheWhisper"] = "Ativar o WhatTheWhisper",
	["Route whispers into the messenger instead of the default chat frame."] =
		"Leva os sussurros para o mensageiro em vez da janela de chat comum.",
	["Open on new whisper"] = "Abrir a cada sussurro novo",
	["Show the messenger automatically when someone whispers you."] =
		"Mostra o mensageiro sozinho quando alguém sussurra para você.",
	["Auto-switch to new conversations"] = "Mudar sozinho para as conversas novas",
		"Sair do que você está lendo vem desligado de fábrica.",
	["Minimap button"] = "Botão no minimapa",
	["Show a button on the minimap to toggle the messenger."] =
		"Mostra um botão no minimapa para abrir e fechar o mensageiro.",
	["Keep messenger open in combat"] = "Manter o mensageiro aberto em combate",

	-- Configurações: aparência
	["Skin"] = "Estilo",
	["Font"] = "Fonte",
	["Font size"] = "Tamanho da fonte",
	["Background opacity"] = "Opacidade do fundo",
	["Corner radius"] = "Raio dos cantos",
	["Density"] = "Densidade",
	["Comfortable"] = "Folgada",
	["Compact"] = "Compacta",
	["Sidebar width"] = "Largura da barra lateral",
	["Use class colours"] = "Usar as cores das classes",
	["Show timestamps"] = "Mostrar o horário",
	["24 hour"] = "24 horas",
	["12 hour"] = "12 horas",
	["Show avatars"] = "Mostrar avatares",
	["Avatar style"] = "Estilo do avatar",
	["Automatic"] = "Automático",
	["The game's chat font"] = "Fonte do chat do jogo",
	["Class icon"] = "Ícone da classe",
	["Initials"] = "Iniciais",
	["Chat bubbles"] = "Balões de fala",
	["Group messages"] = "Agrupar mensagens",
	["Collapse consecutive messages from the same player."] =
		"Junta as mensagens seguidas do mesmo jogador.",
	["Show date separators"] = "Mostrar separadores de data",
	["Bubble opacity"] = "Opacidade dos balões",
	["Message spacing"] = "Espaço entre as mensagens",

	-- Configurações: disposição
	["Layout"] = "Disposição",
	["Sidebar"] = "Barra lateral",
	["Tabbed"] = "Em abas",
	["Hybrid"] = "Híbrida",
	["Close tabs after"] = "Fechar as abas depois de",
	["Never"] = "Nunca",
	["%d minutes"] = "%d minutos",
	["Blink unread tabs"] = "Piscar as abas não lidas",
	["Open a tab for every conversation"] = "Abrir uma aba para cada conversa",
	["Snap windows together"] = "Encaixar as janelas entre si",
	["Lock window position"] = "Travar a posição da janela",
	["Remember window positions"] = "Lembrar a posição das janelas",

	-- Configurações: histórico
	["Keep history"] = "Guardar o histórico",
	["Disabled"] = "Desligado",
	["This session"] = "Esta sessão",
	["1 day"] = "1 dia",
	["7 days"] = "7 dias",
	["30 days"] = "30 dias",
	["Unlimited"] = "Sem limite",
	["Max messages per conversation"] = "Máx. de mensagens por conversa",
	["Max conversations"] = "Máx. de conversas",
	["Stored messages: %d in %d conversations"] =
		"Mensagens guardadas: %d em %d conversas",
	["Estimated size: %s"] = "Tamanho estimado: %s",
	["Clear all history"] = "Apagar todo o histórico",

	-- Configurações: sons
	["Sound for friends and guild"] = "Som para amigos e guilda",
	["Same as other whispers"] = "Igual aos outros sussurros",
	["Friends, guildmates and Battle.net friends."] = "Amigos, membros da guilda e amigos da Battle.net.",
	["%d unread"] = "%d não lida(s)",
	["No new messages"] = "Nenhuma mensagem nova",
	["Repeat sound cooldown"] = "Espera entre sons repetidos",
	["%d seconds"] = "%d segundos",
	["Do not disturb"] = "Não perturbe",
	["Silence everything until you turn this off."] =
		"Silencia tudo até você desligar isto.",
	["Mute in combat"] = "Silenciar em combate",
	["Mute in dungeons"] = "Silenciar em masmorras",
	["Mute in raids"] = "Silenciar em raides",
	["Mute in arenas"] = "Silenciar em arenas",
	["Mute in battlegrounds"] = "Silenciar em campos de batalha",
	["None"] = "Nenhum",
	["Custom file"] = "Arquivo próprio",

	-- Configurações: notificações
	["Show toast notifications"] = "Mostrar avisos flutuantes",
	["Toast position"] = "Posição dos avisos",
	["Not spam"] = "Não é spam",
	["Mark as spam"] = "Marcar como spam",
	["Filtered"] = "Filtrado",
	["Spam filter"] = "Filtro de spam",
	["Filter whispers containing"] = "Filtrar sussurros contendo",
	["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] = "Palavras ou frases separadas por vírgulas. Só desconhecidos são filtrados, nunca amigos, membros da guilda ou quem você já escreveu. Sussurros filtrados ficam guardados, em silêncio, no fim da lista.",
	["Also in dungeons, raids and PvP"] = "Também em masmorras, raides e JxJ",
	["Off: inside an instance a whisper only shows a card and plays its sound."] = "Desligado: dentro de uma instância, um sussurro só mostra o aviso e toca o som.",
	["Invite to guild"] = "Convidar para a guilda",
	["Hello! This is a test."] = "Olá! Isto é um teste.",
	["Drag to move"] = "Arraste para mover",
	["Right-click when done."] = "Botão direito ao terminar.",
	["Click to show"] = "Clique para mostrar",
	["Report"] = "Denunciar",
	["Only whispers from this session can be reported."] = "Só é possível denunciar sussurros desta sessão.",
	["Right-click %s, then choose Report in the menu."] = "Clique com o botão direito em %s e escolha Denunciar no menu.",
	["Where you put it"] = "Onde você colocou",
	["Move notifications"] = "Mover avisos",
	["Drag the sample anywhere on the screen. Right-click it when done."] = "Arraste o exemplo para qualquer lugar da tela. Clique com o botão direito ao terminar.",
	["Move"] = "Mover",
	["Notification size"] = "Tamanho do aviso",
	["Show a test notification"] = "Mostrar um aviso de teste",
	["Test"] = "Testar",
	["Top right"] = "Canto superior direito",
	["Top left"] = "Canto superior esquerdo",
	["Bottom right"] = "Canto inferior direito",
	["Bottom left"] = "Canto inferior esquerdo",
	["Toast duration"] = "Duração dos avisos",
	["Flash taskbar icon"] = "Piscar o ícone na barra de tarefas",
	["Show unread badge"] = "Mostrar o contador de não lidas",
	["Summarise repeated messages"] = "Resumir as mensagens repetidas",

	-- Configurações: animações
	["Animation level"] = "Nível de animação",
	["Off"] = "Desligadas",
	["Reduced"] = "Reduzidas",
	["Normal"] = "Normais",
	["Fancy"] = "Caprichadas",
	["Smooth scrolling"] = "Rolagem suave",

	-- Configurações: combate
	["Entering combat"] = "Ao entrar em combate",
	["Do nothing"] = "Não fazer nada",
	["Fade conversations"] = "Esmaecer as conversas",
	["Minimize conversations"] = "Minimizar as conversas",
	["Hide conversations"] = "Ocultar as conversas",
	["Leaving combat"] = "Ao sair do combate",
	["Restore previous state"] = "Voltar ao estado anterior",
	["Stay hidden"] = "Continuar oculto",
	["Combat fade opacity"] = "Opacidade ao esmaecer em combate",

	-- Configurações: links e emoticons
	["Detect links"] = "Detectar links",
	["Highlight links in messages and make them clickable."] =
		"Destaca os links nas mensagens e deixa clicar neles.",
	["Link colour"] = "Cor dos links",
	["Emoticon style"] = "Estilo dos emoticons",
	["Text"] = "Texto",
	["Coloured text"] = "Texto colorido",
	["Images"] = "Imagens",
	["Convert raid target markers"] = "Converter as marcas de alvo",

	-- Configurações: avançado
	["Debug messages"] = "Mensagens de depuração",
	["Reset everything"] = "Redefinir tudo",
	["Profile"] = "Perfil",
	["Diagnostics"] = "Diagnóstico",
	["Client"] = "Cliente",
	["Reset window positions"] = "Redefinir a posição das janelas",

	-- Seletor de emoji
	["Smileys"] = "Carinhas",
	["Symbols"] = "Símbolos",
	["Markers"] = "Marcas",
	["Recent"] = "Recentes",

	-- Avisos
	["%s is offline. Message not delivered."] =
		"%s está desconectado. A mensagem não foi entregue.",
	["Message too long, sent as %d parts."] =
		"Mensagem longa demais, enviada em %d partes.",

	-- Ajuda dos comandos
	["Commands:"] = "Comandos:",
	["/wtw - toggle the messenger"] = "/wtw - abre ou fecha o mensageiro",
	["Right-click for the list"] = "Clique direito para ver a lista",
	["Mark all as read"] = "Marcar tudo como lido",
	["Hide minimap button"] = "Ocultar o botão do minimapa",
	["/wtw config - open settings"] = "/wtw config - abre as configurações",
	["/wtw <name> - open a conversation"] = "/wtw <nome> - abre uma conversa",
	["/wtw clear - clear all history"] = "/wtw clear - apaga todo o histórico",
	["/wtw diag - print client diagnostics"] =
		"/wtw diag - mostra o diagnóstico do cliente",

	-- Rótulos adicionados com o esquema das configurações
	["Drop shadows"] = "Sombras",
	["Square"] = "Retos",
	["Round"] = "Arredondados",
	["Always"] = "Sempre",
	["Timestamp on hover"] = "Horário ao passar o mouse",
	["Maximum toasts"] = "Máx. de avisos ao mesmo tempo",
	["Show delivery state"] = "Mostrar o estado da entrega",
	["Show whether the server accepted each message you send."] =
		"Mostra se o servidor aceitou cada mensagem que você envia.",
	["Mark read when focused"] = "Marcar como lida ao trazer para a frente",
	["Reset all settings?"] = "Redefinir todas as configurações?",
	["Every option goes back to its default. Message history is not touched."] =
		"Cada opção volta ao valor de fábrica. O histórico de mensagens não é tocado.",
	["Reset"] = "Redefinir",
	["Enter a character name"] = "Escreva o nome de um personagem",
	["Name"] = "Nome",
	["Open"] = "Abrir",
	["Whisper a player"] = "Sussurrar para um jogador",
	["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."] =
		"Algo deu errado várias vezes, então os sussurros voltaram para a janela de chat. /wtw debug para os detalhes.",
	["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."] =
		"Aqui os addons não conseguem ler os sussurros, então eles aparecem na janela de chat.",
	["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."] =
		"Aqui os addons ainda não conseguem ler os sussurros. Eles estão na janela de chat e vão aparecer aqui quando você sair.",
	["Whispers cannot be sent from here. Use the game's own chat box."] =
		"Daqui não dá para enviar sussurros. Use o chat do jogo.",
	["Keep whispers in the chat frame"] =
		"Manter os sussurros na janela de chat",
	["Show hidden message"] =
		"Mostrar a mensagem ocultada",
	["Save"] =
		"Salvar",
	["Shown instead of their name, here only"] =
		"Aparece no lugar do nome, só aqui",
	["Nickname"] =
		"Apelido",
	["Remove nickname"] =
		"Remover o apelido",
	["Change nickname"] =
		"Mudar o apelido",
	["Add a nickname"] =
		"Dar um apelido",
	["Message hidden by the game's chat filter."] =
		"Mensagem ocultada pelo filtro de chat do jogo.",
	["Your game gives every whisper its own chat tab, beside this window."] =
		"Seu jogo dá a cada sussurro uma aba de chat própria, ao lado desta janela.",
	["The game opens its own whisper windows"] =
		"O jogo abre as próprias janelas de sussurro",
	["Debug logging on."] = "Registro de depuração ligado.",
	["Debug logging off."] = "Registro de depuração desligado.",
	["/wtw show / hide - open or close the messenger"] =
		"/wtw show / hide - abre ou fecha o mensageiro",
	["/wtw debug - toggle developer logging"] =
		"/wtw debug - liga ou desliga o registro de desenvolvimento",
	["/wtw reset - restore default settings"] =
		"/wtw reset - restaura as configurações de fábrica",
	["WhatTheWhisper is ready. Type /wtw to open it."] =
		"O WhatTheWhisper está pronto. Escreva /wtw para abrir.",
	["Theme"] = "Tema",
	["Language"] = "Idioma",
	["Independent of the game's own language."] = "Independente do idioma do jogo.",
	["Languages this game client has no font for are not listed."] =
		"Os idiomas para os quais este cliente não tem fonte não aparecem na lista.",
	["Typography"] = "Tipografia",
	["Show chat bubbles"] = "Mostrar balões de fala",
	["Mode"] = "Modo",
	["Nothing logged yet."] = "Ainda não há nada no registro.",
	["/wtw debug log - show the last few entries"] =
		"/wtw debug log - mostra as últimas entradas",
	["Open when you start a whisper"] = "Abrir quando você começar um sussurro",
	["Typing /w in the default chat box opens that conversation here."] =
		"Escrever /w no chat comum abre aqui aquela conversa.",
	["A character here has a first and a second name, both letters only."] = "Aqui um personagem tem nome e sobrenome, ambos só com letras.",
	["There are no public profile sites for this version of the game yet."] = "Ainda não há sites de perfis públicos para esta versão do jogo.",
	["The profile sites do not cover this region."] = "Os sites de perfis não cobrem esta região.",
	["This realm's name cannot be turned into a web address here."] = "O nome deste reino não pode ser transformado em um endereço da web aqui.",
	["Click an address, then press Ctrl+C to copy it."] = "Clique em um endereço e pressione Ctrl+C para copiá-lo.",
	["Remove friend"] = "Remover amigo",
	["Unignore"] = "Deixar de ignorar",
	["Show whispers"] = "Mostrar sussurros",
	["Messenger only"] = "Só no mensageiro",
	["Messenger and chat"] = "Mensageiro e chat",
	["For whispers you receive and whispers you send. Nothing is lost either way."] = "Vale para sussurros recebidos e enviados. Nada se perde em nenhum dos casos.",
	["New whispers open"] = "Novos sussurros abrem",
	["In the messenger"] = "No mensageiro",
	["In their own window"] = "Em uma janela própria",
	["Sent"] = "Enviada",
	["Send again"] = "Enviar de novo",
	["aka"] = "vulgo",
	["Could not add %s as a friend. Type /friend %s in the chat box instead."] =
		"Não foi possível adicionar %s como amigo. Digite /friend %s no chat.",
	["%s is offline, or no character has that name."] = "%s está offline, ou nenhum personagem tem esse nome.",
	["More"] = "Mais",
	["Next match"] = "Próximo resultado",
	["Previous match"] = "Resultado anterior",
	["Also close the game's whisper tab"] = "Fechar também a aba de sussurro do jogo",
	["Closing a conversation here also closes the game's own chat tab for that person."] =
		"Fechar uma conversa aqui também fecha a aba de chat do jogo dessa pessoa.",
	["Opening the messenger"] = "Abrir o mensageiro",
	["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."] =
		"Com o mensageiro aberto, um novo sussurro leva você à conversa dele. Desligado: ele espera na lista.",
	["Names"] = "Nomes",
	["Automatic: only for players from another realm."] = "Automático: só para jogadores de outro reino.",
	["Whispers"] = "Sussurros",
	["Conversation list"] = "Lista de conversas",
	["How tall each row in the list is."] = "A altura de cada linha da lista.",
	["Time and date"] = "Hora e data",
	["Pointing at a message still shows when it was sent."] =
		"Apontar para uma mensagem ainda mostra quando ela foi enviada.",
	["Clock"] = "Relógio",
	["Date format"] = "Formato de data",
	["For the date lines in a conversation and older entries in the list."] =
		"Para as linhas de data de uma conversa e as entradas mais antigas da lista.",
	["Read and delivered"] = "Lida e entregue",
	["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."] =
		"Abrir uma conversa a marca como lida. Desligado: ela fica não lida até você marcá-la.",
	["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."] =
		"Barra lateral: todas as conversas numa lista. Abas: uma aba para cada conversa aberta. Híbrida: as duas.",
	["Off: only conversations you open yourself get a tab."] =
		"Desligado: só as conversas que você mesmo abre ganham uma aba.",
	["Read tabs nobody has written in for that long. Pinned ones stay."] =
		"Abas lidas em que ninguém escreveu por esse tempo. As fixadas ficam.",
	["Conversation windows dragged close to another window line up with it."] =
		"Janelas de conversa arrastadas para perto de outra janela se alinham a ela.",
	["Where the messenger was and how large, kept across logins."] =
		"Onde o mensageiro estava e de que tamanho, mantido entre sessões.",
	["Past this, the oldest messages go first."] = "Acima disso, as mensagens mais antigas saem primeiro.",
	["Past this, the conversations quiet the longest go first. Pinned ones are kept."] =
		"Acima disso, as conversas paradas há mais tempo saem primeiro. As fixadas são mantidas.",
	["Sound while the messenger is closed"] = "Som com o mensageiro fechado",
	["Sound while the messenger is open"] = "Som com o mensageiro aberto",
	["For a whisper in a conversation you are not looking at."] =
		"Para um sussurro numa conversa que você não está vendo.",
	["Sound when someone says your name"] = "Som quando alguém diz seu nome",
	["Comes before all the others, in group chats and channels too."] =
		"Vem antes de todos os outros, também em chats de grupo e canais.",
	["Sound when a conversation window opens"] = "Som ao abrir uma janela de conversa",
	["One sound per conversation in this time, however many messages arrive."] =
		"Um som por conversa nesse intervalo, não importa quantas mensagens cheguem.",
	["Custom sound file"] = "Arquivo de som próprio",
	["Played by every sound set to Custom file. For example:"] =
		"Usado por todo som definido como “Arquivo próprio”. Por exemplo:",
	["A small card for a whisper you cannot see right now."] =
		"Um pequeno cartão para um sussurro que você não está vendo agora.",
	["A card that stands for several messages says how many, as in (3)."] =
		"Um cartão que reúne várias mensagens mostra quantas são, como em (3).",
	["Elsewhere"] = "Em outros lugares",
	["The unread count on the minimap button."] = "O número de não lidas no botão do minimapa.",
	["When a whisper arrives while the game is in the background."] =
		"Quando chega um sussurro com o jogo em segundo plano.",
	["Open when you send a whisper"] = "Abrir quando você envia um sussurro",
	["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."] =
		"Um sussurro enviado pelo chat padrão, por uma macro ou por outro addon abre aqui a conversa dele. Desligado: ele continua salvo no histórico.",
	["Window layer"] = "Camada da janela",
	["Above the game's windows"] = "Acima das janelas do jogo",
	["Level with the game's windows"] = "No mesmo nível das janelas do jogo",
	["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."] =
		"No mesmo nível, uma bolsa ou a ficha do personagem abertas depois cobrem o mensageiro até você clicar nele.",
	["Choose a picture..."] = "Escolher imagem…",
	["Change picture..."] = "Trocar imagem…",
	["Remove picture"] = "Remover imagem",
	["Choose a picture"] = "Escolher imagem",
	["For %s. Only you see it."] = "Para %s. Só você vê.",
	["This client has no icons to choose from."] = "Este cliente não tem ícones para escolher.",
	["Use the default picture"] = "Usar a imagem padrão",
	["Group chats and channels"] = "Chats de grupo e canais",
	["With other WhatTheWhisper users"] = "Com outros usuários do WhatTheWhisper",
	["Stop zone alerts"] = "Parar avisos de zona",
	["Tell me when they change zone"] = "Avisar quando mudar de zona",
	["%s is now in %s."] = "%s agora está em %s.",
	["Has WhatTheWhisper"] = "Tem WhatTheWhisper",
	["Message request"] = "Pedido de mensagem",
	["Accept"] = "Aceitar",
	["Whisper %s"] = "Sussurrar para %s",
	["Block %s..."] = "Bloquear %s…",
	["Channel spam"] = "Spam nos canais",
	["Hide channel spam"] = "Ocultar spam dos canais",
	["In the messenger and the game's chat"] = "No mensageiro e no chat do jogo",
	["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."] =
		"Só Comércio, Geral e outros canais. Sussurros e chats de guilda, grupo e raide nunca são tocados, e em Mítica+, lutas contra chefes e JxJ nada é ocultado do chat do jogo.",
	["Sales and boosting"] = "Vendas e boosts",
	["Boosts, carries, gold and cheap services."] = "Boosts, carregadas, ouro e serviços baratos.",
	["Guild recruitment"] = "Recrutamento de guildas",
	["Guilds and communities looking for members."] = "Guildas e comunidades procurando membros.",
	["WTS, WTB and LFW"] = "WTS, WTB e LFW",
	["Every buy and sell line. Trade chat is mostly these, so this one is off by default."] =
		"Toda linha de compra e venda. O chat de Comércio é quase só isso, então vem desligado.",
	["Link spam"] = "Spam de links",
	["Lines made of four or more links, and the joke links that go round."] =
		"Linhas com quatro ou mais links, e os links de piada que circulam.",
	["Also hide channel lines containing"] = "Também ocultar linhas de canal que contenham",
	["Words or phrases, separated by commas."] = "Palavras ou frases, separadas por vírgulas.",
	["Group chats"] = "Chats de grupo",
	["Channels"] = "Canais",
	["Channel"] = "Canal",
	["Group chat"] = "Chat de grupo",
	["Party"] = "Grupo",
	["Raid"] = "Raide",
	["Instance"] = "Instância",
	["Officer"] = "Oficiais",
	["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."] =
		"Chat de grupo, raide, instância, guilda e oficiais como conversas próprias. Continuam também no chat do jogo e só tocam um som quando alguém diz seu nome.",
	["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."] =
		"Comércio, Geral, ProcurandoGrupo e seus próprios canais como conversas. Só contam como não lidas quando alguém diz seu nome.",
	["typing..."] = "digitando…",
	["Seen"] = "Vista",
	["React"] = "Reagir",
	["Remove reaction"] = "Remover reação",
	["Okay"] = true,
	["Love"] = "Amei",
	["Haha"] = true,
	["Wow"] = true,
	["Sad"] = "Triste",
	["Fire"] = "Fogo",
	["Talk to WhatTheWhisper on the other end"] = "Falar com o WhatTheWhisper do outro lado",
	["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."] =
		"Reações, “digitando” e “Vista” com quem também usa este addon. Nunca é enviado a mais ninguém.",
	["Typing indicator"] = "Indicador de digitação",
	["Show when they are typing, and let them see when you are."] =
		"Mostrar quando estão digitando, e deixar que vejam quando você está.",
	["Read receipts"] = "Confirmações de leitura",
	["Show Seen under your message, and let them see when you have read theirs."] =
		"Mostrar “Vista” sob sua mensagem, e deixar que vejam quando você leu as deles.",
	["Reply"] = "Responder",
	["Cancel reply"] = "Cancelar resposta",
	["Requests"] = "Pedidos",
	["Request"] = "Pedido",
	["Accept request"] = "Aceitar pedido",
	["Blocked"] = "Bloqueado",
	["Unblock"] = "Desbloquear",
	["Block..."] = "Bloquear…",
	["Block for a day"] = "Bloquear por um dia",
	["Block for a week"] = "Bloquear por uma semana",
	["Block for good"] = "Bloquear para sempre",
	["Message requests"] = "Pedidos de mensagem",
	["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."] =
		"O primeiro sussurro de um desconhecido espera em silêncio em Pedidos até você aceitar ou responder. Amigos, colegas de guilda e amigos da Battle.net nunca são retidos.",
	["Blocked players"] = "Jogadores bloqueados",
	["Unblock everyone"] = "Desbloquear todos",
	["Stop online alerts"] = "Parar avisos de conexão",
	["Tell me when they come online"] = "Avisar quando ficar online",
	["%s is now online."] = "%s agora está online.",
	["Zone in the list"] = "Zona na lista",
	["Where friends and guildmates are, beside their name."] =
		"Onde amigos e colegas de guilda estão, ao lado do nome.",
	["Note"] = "Nota",
	["Add a note"] = "Adicionar nota",
	["Edit note"] = "Editar nota",
	["Remove note"] = "Remover nota",
	["Only you can see this"] = "Só você pode ver isto",
	["Attach to the minimap"] = "Prender ao minimapa",
	["Place anywhere on screen"] = "Colocar em qualquer lugar da tela",
	["Button position"] = "Posição do botão",
	["On the minimap"] = "No minimapa",
	["Anywhere on screen"] = "Em qualquer lugar da tela",
	["Drag the button to move it. Off the minimap it can go anywhere."] =
		"Arraste o botão para movê-lo. Fora do minimapa, ele pode ir a qualquer lugar.",
	["WhatTheWhisper is still loading. Try again in a moment."] =
		"O WhatTheWhisper ainda está carregando. Tente de novo em instantes.",
	["Done"] = "Pronto",
	["Select several"] = "Selecionar várias",
	["Select all"] = "Selecionar todas",
	["Select none"] = "Desmarcar todas",
	["Delete (%d)"] = "Excluir (%d)",
	["Delete %d conversations?"] = "Excluir %d conversas?",
	["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."] =
		"Isto remove %d conversas e suas %d mensagens salvas. Os apelidos são mantidos. Não dá para desfazer.",
	["Jump to latest"] = "Ir para a mais recente",
	["New messages"] = "Novas mensagens",
	["Save as quick reply"] = "Salvar como resposta rápida",
	["Saved as a quick reply."] = "Salva como resposta rápida.",
	["That is already one of your quick replies."] = "Essa já é uma das suas respostas rápidas.",
	["Your quick replies are full. Remove one first."] =
		"Suas respostas rápidas estão cheias. Remova uma primeiro.",
	["Delete message"] = "Excluir mensagem",
	["The message is removed from your history. It is not removed for %s."] =
		"A mensagem é removida do seu histórico. Ela não é removida para %s.",
	["Nicknames"] = "Apelidos",
	["After the name"] = "Depois do nome",
	["Before the name"] = "Antes do nome",
	["Instead of the name"] = "No lugar do nome",
	["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."] =
		"Como a lista e o cabeçalho da conversa mostram um apelido que você deu. Com “No lugar do nome”, apontar para a imagem no cabeçalho ainda mostra quem é.",
	["Battle.net friend"] = "Amigo da Battle.net",
})
