-- Português (Brasil). Entradas que faltarem usam o inglês (Locales\enUS.lua).

local _, ns = ...
if GetLocale() ~= "ptBR" then
  return
end
local L = ns.L

L.ON = "ligado"
L.OFF = "desligado"
L.YES = "sim"
L.NO = "não"
L.ACTIVE = "ativa"
L.NOT_AVAILABLE = "indisponível"
L.FINE_INACTIVE = "indisponível aqui (passos de 5 metros)"

L.STATUS = "%s, %d alcances mensuráveis, distância fina: %s, esmaecer fora da linha de visão: %s, mensagens de aprendizado: %s."
L.NOTHING_LEARNED = "Nada aprendido ainda. Valor inicial: %s m no mesmo nível."
L.LEARNED_FROM = "Aprendido de %d pulls: %s m no mesmo nível, %s m por nível de diferença."
L.LEARNED_EXTRA = "Também usa %d não-pulls e %d pulls embutidos."
L.LEARNED_PULL = "Pull aprendido: inimigo %+d níveis, a %s m. Agora %s m no mesmo nível (de %d pulls)."
L.LOOT_STATUS = "Ao saquear, abrir ou coletar: %s m a mais (de %d pulls ao saquear, usado a partir de %d)."
L.LEARNED_LOOT = "Pull aprendido ao saquear: inimigo %+d níveis, a %s m. Ao saquear, as barras agora somam %s m (de %d pulls ao saquear)."

L.HELP = {
  "/pr  - abrir as opções",
  "/pr on | off  - mostrar ou ocultar as barras",
  "/pr minimap  - mostrar ou ocultar o botão do minimapa",
  "/pr focus  - barras só para o seu alvo e o inimigo sob o mouse (ligar/desligar)",
  "/pr sound  - som de aviso quando uma barra enche (ligar/desligar)",
  "/pr flash  - brilho na tela quando uma barra enche (ligar/desligar)",
  "/pr lead <metros>  - a barra começa a encher estes metros antes do raio (padrão 15)",
  "/pr size <número>  - tamanho da barra, p. ex. 1.5 (padrão 1)",
  "/pr height <número>  - subir ou descer a barra (padrão 6)",
  "/pr los  - esmaecer barras de inimigos escondidos atrás de paredes ou colinas (ligar/desligar)",
  "/pr messages  - mensagem no chat para cada pull aprendido (ligar/desligar)",
  "/pr base <metros>  - raio inicial no mesmo nível enquanto pouco foi aprendido (padrão 14)",
  "/pr export | import  - compartilhar o que foi aprendido (cole exportações longas na janela de importação)",
  "/pr forget  - esquecer tudo o que foi aprendido",
  "/pr reset  - redefinir as configurações (o que foi aprendido é mantido)",
  "/pr status  - mostrar o que o PullRadar sabe agora",
  "/pr debug  - janela de depuração para o seu alvo (ligar/desligar)",
}
L.BARS_ON = "Barras ligadas."
L.BARS_OFF = "Barras desligadas."
L.MINIMAP_SHOWN = "Botão do minimapa visível."
L.MINIMAP_HIDDEN = "Botão do minimapa oculto. Traga-o de volta com /pr minimap."
L.TOGGLED_FOCUS = "Só alvo e mouse: %s"
L.TOGGLED_SOUND = "Som de aviso: %s"
L.TOGGLED_FLASH = "Brilho de aviso: %s"
L.TOGGLED_DEBUG = "Janela de depuração: %s"
L.LEAD_SET = "Agora a barra começa a encher %s m antes do raio."
L.LEAD_INVALID = "Informe um número de 5 a 40, p. ex. /pr lead 15"
L.SIZE_SET = "Tamanho da barra: %s"
L.SIZE_INVALID = "Informe um número de 0.5 a 3, p. ex. /pr size 1.5"
L.HEIGHT_SET = "Altura da barra: %s"
L.HEIGHT_INVALID = "Informe um número de -50 a 100, p. ex. /pr height 10"
L.MESSAGES_SET = "Mensagens de aprendizado: %s"
L.BASE_SET = "Valor inicial: %s m no mesmo nível."
L.BASE_INVALID = "Informe um número de 5 a 45, p. ex. /pr base 14"
L.FORGOT = "Tudo o que foi aprendido foi esquecido."
L.RESET_DONE = "Configurações redefinidas. O que foi aprendido é mantido."
L.UPDATE_AVAILABLE = "Há uma versão mais nova do PullRadar (%s, você tem a %s). Atualize pelo CurseForge."

L.EXPORT_TITLE = "Seus pulls aprendidos. Pressione Ctrl+C para copiar."
L.IMPORT_TITLE = "Cole uma exportação do PullRadar com Ctrl+V e clique em Importar."
L.IMPORT_BUTTON = "Importar"
L.IMPORTED = "Importados %d pulls e %d não-pulls."
L.IMPORT_INVALID = "Isso não é uma exportação do PullRadar (ela começa com PR1:)."
L.IMPORT_NOTHING_NEW = "Nada novo: você já tem todos esses pulls."
L.IMPORT_TOO_LONG = "Isso é longo demais para o chat e pode estar cortado. Cole nesta janela."

L.LOS_UNAVAILABLE = "Este cliente não tem uma configuração para placas de nome ocultas, então o esmaecimento fora da linha de visão não está disponível."
L.LOS_COMBAT = "Não é possível alterar em combate. Tente de novo depois da luta."
L.LOS_ON = "Esmaecer fora da linha de visão ligado: inimigos escondidos atrás de paredes ou colinas (vistos da sua câmera) ficam com placa de nome e barra esmaecidas."
L.LOS_OFF = "Esmaecer fora da linha de visão desligado."
L.LOS_FAILED = "Não foi possível alterar a configuração."

L.SECTION_DISPLAY = "Exibição"
L.SECTION_WARNINGS = "Avisos"
L.SECTION_LEARNING = "Aprendizado"
L.SECTION_TROUBLESHOOTING = "Solução de problemas"
L.OPT_ENABLED = "Mostrar barras"
L.OPT_ENABLED_TIP = "Mostra acima das placas de nome inimigas uma barra que enche conforme você se aproxima do raio de aggro."
L.OPT_FOCUS = "Só alvo e mouse"
L.OPT_FOCUS_TIP = "Barras só para o seu alvo e o inimigo sob o mouse. Menos poluição em áreas cheias; o PullRadar continua medindo e aprendendo com todos os inimigos."
L.OPT_LEAD = "Começar a encher"
L.OPT_LEAD_TIP = "Quantos metros antes do raio de aggro a barra começa a encher."
L.OPT_SIZE = "Tamanho da barra"
L.OPT_SIZE_TIP = "Escala da barra."
L.OPT_HEIGHT = "Altura da barra"
L.OPT_HEIGHT_TIP = "Distância da barra acima da placa de nome, em pixels."
L.OPT_LOS = "Esmaecer inimigos escondidos"
L.OPT_LOS_TIP = "Usa uma configuração do próprio WoW que esmaece as placas de nome (e barras) de inimigos escondidos atrás de paredes ou colinas, vistos da sua câmera. Um addon não sabe o que um inimigo realmente vê, então isso é uma aproximação."
L.OPT_MINIMAP = "Mostrar botão do minimapa"
L.OPT_MINIMAP_TIP = "Mostra o botão do PullRadar no minimapa. Clique esquerdo: opções; clique direito: mostrar ou ocultar barras; arraste para mover."
L.OPT_SOUND = "Som de aviso"
L.OPT_SOUND_TIP = "Toca um som quando uma barra enche, ou seja, logo antes de você puxar. No máximo a cada poucos segundos."
L.OPT_FLASH = "Brilho na tela"
L.OPT_FLASH_TIP = "Faz as bordas da tela brilharem em vermelho por um instante quando uma barra enche."
L.OPT_MESSAGES = "Mensagem por pull aprendido"
L.OPT_MESSAGES_TIP = "Escreve uma linha curta no chat quando o PullRadar aprende com um pull."
L.OPT_BASE = "Raio inicial"
L.OPT_BASE_TIP = "Raio de aggro no mesmo nível usado até haver pulls aprendidos suficientes."
L.OPT_EXPORT = "Exportar pulls aprendidos"
L.OPT_EXPORT_BUTTON = "Exportar"
L.OPT_EXPORT_TIP = "Mostra tudo o que foi aprendido como uma linha de texto para copiar e compartilhar."
L.OPT_IMPORT = "Importar pulls"
L.OPT_IMPORT_BUTTON = "Importar"
L.OPT_IMPORT_TIP = "Adiciona aos seus os pulls da exportação de outra pessoa."
L.OPT_FORGET = "Esquecer pulls aprendidos"
L.OPT_FORGET_BUTTON = "Esquecer"
L.OPT_FORGET_TIP = "Apaga tudo o que o PullRadar aprendeu e começa do zero."
L.OPT_FORGET_CONFIRM = "Esquecer tudo o que o PullRadar aprendeu?"
L.OPT_RESET = "Redefinir configurações"
L.OPT_RESET_BUTTON = "Redefinir"
L.OPT_RESET_TIP = "Volta todas as configurações ao padrão. O que foi aprendido é mantido."
L.OPT_DEBUG = "Janela de depuração"
L.OPT_DEBUG_TIP = "Mostra o que o PullRadar mede e supõe sobre o seu alvo e por que pulls foram ou não aprendidos. Útil para relatar erros."
L.FORMAT_YARDS = "%d m"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "Clique para abrir as opções."

L.MINIMAP_LEFT = "Clique esquerdo: opções"
L.MINIMAP_RIGHT = "Clique direito: mostrar ou ocultar barras"
L.MINIMAP_DRAG = "Arrastar: mover este botão"

L.DEBUG_TITLE = "depuração"
L.DEBUG_YOU = "Você: em combate %s, em furtividade %s, distância fina %s"
L.DEBUG_MODEL = "Modelo: %s m no mesmo nível, %s m/nível (%d pulls, %d não-pulls, %d embutidos)"
L.DEBUG_NO_TARGET = "Alvo: nenhum (selecione um inimigo vermelho para ver detalhes)"
L.DEBUG_TARGET = "Alvo: nível %+d%s"
L.DEBUG_STEP = "Passo de alcance: %s-%s m"
L.DEBUG_DISTANCE = "Distância: %s m (%s-%s), %s"
L.DEBUG_FINE = "fina"
L.DEBUG_STEPS = "passos de 5 metros"
L.DEBUG_TIMED = "passos de 5 metros + tempo"
L.DEBUG_TRACKING = "Candidatos: %d, velocidade do inimigo: %s m/s, reinícios: %d"
L.DEBUG_RADIUS = "Raio de aggro: %s m, barra: %d%%"
L.DEBUG_RECENT = "Recentes:"
L.DEBUG_IGNORED_COMBAT = "Pull não aprendido: você já estava em combate"
L.DEBUG_IGNORED_STEALTH = "Pull não aprendido: você estava em furtividade"
L.DEBUG_IGNORED_ACTION = "Pull não aprendido: você atacou ou lançou um feitiço %.1f s antes"
L.DEBUG_IGNORED_UNMEASURED = "Pull não aprendido: o inimigo não foi medido logo antes"
L.DEBUG_IGNORED_FAR = "Pull não aprendido: o inimigo estava além do alcance mensurável"
L.DEBUG_IGNORED_LEVEL = "Pull não aprendido: nível ??"
L.DEBUG_IGNORED_TARGET = "Pull não aprendido: o inimigo foi atrás de outra pessoa"
L.DEBUG_IGNORED_ACTED = "Pull não aprendido: você atacou ou lançou um feitiço antes de ficar claro se o inimigo estava atrás de você"
L.DEBUG_IGNORED_ODD = "Pull não aprendido: pouco plausível (a menos de 3 m, ou o inimigo estava correndo)"
L.DEBUG_IGNORED_SPAWN = "Pull não aprendido: ninguém se aproximou logo antes (o inimigo pode ter acabado de surgir ou reiniciar)"
L.DEBUG_IGNORED_OUTLIER = "Pull não aprendido: %s m está muito fora do esperado (aggro de grupo?)"
L.DEBUG_LEARNED_PULL = "Pull aprendido: inimigo %+d, %s m"
L.DEBUG_LEARNED_NONPULL = "Não-pull aprendido: o inimigo %+d ficou calmo a %s m, raio agora %s m"
L.DEBUG_LOOT = "Saqueando: %s, a mais %s m (%d pulls ao saquear, usado a partir de %d)"
L.DEBUG_LEARNED_LOOT = "Pull ao saquear aprendido: inimigo %+d, %s m, extra agora %s m"
