-- Italiano. Le voci mancanti usano l'inglese (Locales\enUS.lua).

local _, ns = ...
if GetLocale() ~= "itIT" then
  return
end
local L = ns.L

L.ON = "attivo"
L.OFF = "disattivo"
L.YES = "sì"
L.NO = "no"
L.ACTIVE = "attiva"
L.NOT_AVAILABLE = "non disponibile"
L.FINE_INACTIVE = "non disponibile qui (passi da 5 metri)"

L.STATUS = "%s, %d portate misurabili, distanza precisa: %s, attenuazione fuori vista: %s, messaggi di apprendimento: %s."
L.NOTHING_LEARNED = "Ancora nulla di appreso. Valore iniziale: %s m allo stesso livello."
L.LEARNED_FROM = "Appreso da %d pull: %s m allo stesso livello, %s m per livello di differenza."
L.LEARNED_EXTRA = "Usa anche %d non-pull e %d pull integrati."
L.LEARNED_PULL = "Pull appreso: mob %+d livelli, a %s m. Ora %s m allo stesso livello (da %d pull)."
L.LOOT_STATUS = "Mentre raccogli il bottino, apri o raccogli risorse: %s m in più (da %d pull durante il bottino, usato da %d in poi)."
L.LEARNED_LOOT = "Pull appreso durante il bottino: mob %+d livelli, a %s m. Durante il bottino le barre aggiungono ora %s m (da %d pull durante il bottino)."

L.HELP = {
  "/pr  - apri le opzioni",
  "/pr on | off  - mostra o nascondi le barre",
  "/pr minimap  - mostra o nascondi il pulsante della minimappa",
  "/pr focus  - barre solo per il bersaglio e il mob sotto il mouse (attiva/disattiva)",
  "/pr sound  - suono di avviso quando una barra si riempie (attiva/disattiva)",
  "/pr flash  - lampo sullo schermo quando una barra si riempie (attiva/disattiva)",
  "/pr lead <metri>  - la barra inizia a riempirsi questi metri prima del raggio (predefinito 15)",
  "/pr size <numero>  - dimensione della barra, ad es. 1.5 (predefinito 1)",
  "/pr height <numero>  - alza o abbassa la barra (predefinito 6)",
  "/pr los  - attenua le barre dei mob nascosti dietro muri o colline (attiva/disattiva)",
  "/pr messages  - messaggio in chat per ogni pull appreso (attiva/disattiva)",
  "/pr base <metri>  - raggio iniziale allo stesso livello finché si è appreso poco (predefinito 14)",
  "/pr export | import  - condividi ciò che è stato appreso (incolla le esportazioni lunghe nella finestra di importazione)",
  "/pr forget  - dimentica tutto ciò che è stato appreso",
  "/pr reset  - ripristina le impostazioni (ciò che è stato appreso resta)",
  "/pr status  - mostra cosa sa PullRadar in questo momento",
  "/pr debug  - finestra di debug per il tuo bersaglio (attiva/disattiva)",
}
L.BARS_ON = "Barre attive."
L.BARS_OFF = "Barre disattivate."
L.MINIMAP_SHOWN = "Pulsante della minimappa visibile."
L.MINIMAP_HIDDEN = "Pulsante della minimappa nascosto. Riattivalo con /pr minimap."
L.TOGGLED_FOCUS = "Solo bersaglio e mouse: %s"
L.TOGGLED_SOUND = "Suono di avviso: %s"
L.TOGGLED_FLASH = "Lampo di avviso: %s"
L.TOGGLED_DEBUG = "Finestra di debug: %s"
L.LEAD_SET = "Ora la barra inizia a riempirsi %s m prima del raggio."
L.LEAD_INVALID = "Indica un numero da 5 a 40, ad es. /pr lead 15"
L.SIZE_SET = "Dimensione della barra: %s"
L.SIZE_INVALID = "Indica un numero da 0.5 a 3, ad es. /pr size 1.5"
L.HEIGHT_SET = "Altezza della barra: %s"
L.HEIGHT_INVALID = "Indica un numero da -50 a 100, ad es. /pr height 10"
L.MESSAGES_SET = "Messaggi di apprendimento: %s"
L.BASE_SET = "Valore iniziale: %s m allo stesso livello."
L.BASE_INVALID = "Indica un numero da 5 a 45, ad es. /pr base 14"
L.FORGOT = "Tutto ciò che era stato appreso è stato dimenticato."
L.RESET_DONE = "Impostazioni ripristinate. Ciò che è stato appreso resta."
L.UPDATE_AVAILABLE = "È disponibile una versione più recente di PullRadar (%s, tu hai la %s). Aggiornala tramite CurseForge."

L.EXPORT_TITLE = "I tuoi pull appresi. Premi Ctrl+C per copiare."
L.IMPORT_TITLE = "Incolla un'esportazione di PullRadar con Ctrl+V, poi clicca su Importa."
L.IMPORT_BUTTON = "Importa"
L.IMPORTED = "Importati %d pull e %d non-pull."
L.IMPORT_INVALID = "Questa non è un'esportazione di PullRadar (inizia con PR1:)."
L.IMPORT_NOTHING_NEW = "Niente di nuovo: hai già tutti questi pull."
L.IMPORT_TOO_LONG = "È troppo lungo per la chat e potrebbe essere tagliato. Incollalo in questa finestra."

L.LOS_UNAVAILABLE = "Questo client non ha un'impostazione per le targhette nascoste, quindi l'attenuazione fuori vista non è disponibile."
L.LOS_COMBAT = "Non si può cambiare in combattimento. Riprova dopo lo scontro."
L.LOS_ON = "Attenuazione fuori vista attiva: i mob nascosti dietro muri o colline (visti dalla tua telecamera) hanno targhetta e barra attenuate."
L.LOS_OFF = "Attenuazione fuori vista disattivata."
L.LOS_FAILED = "Impossibile cambiare l'impostazione."

L.SECTION_DISPLAY = "Visualizzazione"
L.SECTION_WARNINGS = "Avvisi"
L.SECTION_LEARNING = "Apprendimento"
L.SECTION_TROUBLESHOOTING = "Risoluzione dei problemi"
L.OPT_ENABLED = "Mostra le barre"
L.OPT_ENABLED_TIP = "Mostra sopra le targhette nemiche una barra che si riempie man mano che ti avvicini al loro raggio di aggro."
L.OPT_FOCUS = "Solo bersaglio e mouse"
L.OPT_FOCUS_TIP = "Barre solo per il tuo bersaglio e il mob sotto il mouse. Meno confusione nelle zone affollate; PullRadar continua a misurare e imparare da tutti i mob."
L.OPT_LEAD = "Inizio riempimento"
L.OPT_LEAD_TIP = "Quanti metri prima del raggio di aggro la barra inizia a riempirsi."
L.OPT_SIZE = "Dimensione della barra"
L.OPT_SIZE_TIP = "Scala della barra."
L.OPT_HEIGHT = "Altezza della barra"
L.OPT_HEIGHT_TIP = "Distanza della barra sopra la targhetta, in pixel."
L.OPT_LOS = "Attenua i mob nascosti"
L.OPT_LOS_TIP = "Usa un'impostazione di WoW che attenua le targhette (e le barre) dei mob nascosti dietro muri o colline, visti dalla tua telecamera. Un addon non può sapere cosa vede davvero un mob: è un'approssimazione."
L.OPT_MINIMAP = "Mostra il pulsante della minimappa"
L.OPT_MINIMAP_TIP = "Mostra il pulsante di PullRadar sulla minimappa. Clic sinistro: opzioni; clic destro: mostra o nascondi le barre; trascinalo per spostarlo."
L.OPT_SOUND = "Suono di avviso"
L.OPT_SOUND_TIP = "Riproduce un suono quando una barra si riempie, cioè poco prima di un pull. Al massimo ogni pochi secondi."
L.OPT_FLASH = "Lampo sullo schermo"
L.OPT_FLASH_TIP = "Fa lampeggiare brevemente di rosso i bordi dello schermo quando una barra si riempie."
L.OPT_MESSAGES = "Messaggio per ogni pull appreso"
L.OPT_MESSAGES_TIP = "Scrive una breve riga in chat quando PullRadar impara da un pull."
L.OPT_BASE = "Raggio iniziale"
L.OPT_BASE_TIP = "Raggio di aggro allo stesso livello usato finché non sono stati appresi abbastanza pull."
L.OPT_EXPORT = "Esporta i pull appresi"
L.OPT_EXPORT_BUTTON = "Esporta"
L.OPT_EXPORT_TIP = "Mostra tutto ciò che è stato appreso come una riga di testo da copiare e condividere."
L.OPT_IMPORT = "Importa pull"
L.OPT_IMPORT_BUTTON = "Importa"
L.OPT_IMPORT_TIP = "Aggiunge ai tuoi i pull dell'esportazione di qualcun altro."
L.OPT_FORGET = "Dimentica i pull appresi"
L.OPT_FORGET_BUTTON = "Dimentica"
L.OPT_FORGET_TIP = "Cancella tutto ciò che PullRadar ha appreso e ricomincia da capo."
L.OPT_FORGET_CONFIRM = "Dimenticare tutto ciò che PullRadar ha appreso?"
L.OPT_RESET = "Ripristina le impostazioni"
L.OPT_RESET_BUTTON = "Ripristina"
L.OPT_RESET_TIP = "Riporta tutte le impostazioni ai valori predefiniti. Ciò che è stato appreso resta."
L.OPT_DEBUG = "Finestra di debug"
L.OPT_DEBUG_TIP = "Mostra cosa PullRadar misura e ipotizza sul tuo bersaglio e perché i pull sono stati appresi o no. Utile per segnalare errori."
L.FORMAT_YARDS = "%d m"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "Clicca per aprire le opzioni."

L.MINIMAP_LEFT = "Clic sinistro: opzioni"
L.MINIMAP_RIGHT = "Clic destro: mostra o nascondi le barre"
L.MINIMAP_DRAG = "Trascina: sposta questo pulsante"

L.DEBUG_TITLE = "debug"
L.DEBUG_YOU = "Tu: in combattimento %s, in furtività %s, distanza precisa %s"
L.DEBUG_MODEL = "Modello: %s m allo stesso livello, %s m/livello (%d pull, %d non-pull, %d integrati)"
L.DEBUG_NO_TARGET = "Bersaglio: nessuno (seleziona un mob rosso per vedere i dettagli)"
L.DEBUG_TARGET = "Bersaglio: livello %+d%s"
L.DEBUG_STEP = "Passo di portata: %s-%s m"
L.DEBUG_DISTANCE = "Distanza: %s m (%s-%s), %s"
L.DEBUG_FINE = "precisa"
L.DEBUG_STEPS = "passi da 5 metri"
L.DEBUG_TIMED = "passi da 5 metri + tempi"
L.DEBUG_TRACKING = "Candidati: %d, velocità del mob: %s m/s, riavvii: %d"
L.DEBUG_RADIUS = "Raggio di aggro: %s m, barra: %d%%"
L.DEBUG_RECENT = "Recenti:"
L.DEBUG_IGNORED_COMBAT = "Pull non appreso: eri già in combattimento"
L.DEBUG_IGNORED_STEALTH = "Pull non appreso: eri in furtività"
L.DEBUG_IGNORED_ACTION = "Pull non appreso: hai attaccato o lanciato un incantesimo %.1f s prima"
L.DEBUG_IGNORED_UNMEASURED = "Pull non appreso: il mob non era stato misurato appena prima"
L.DEBUG_IGNORED_FAR = "Pull non appreso: il mob era oltre la portata misurabile"
L.DEBUG_IGNORED_LEVEL = "Pull non appreso: livello ??"
L.DEBUG_IGNORED_TARGET = "Pull non appreso: il mob è andato verso qualcun altro"
L.DEBUG_IGNORED_ACTED = "Pull non appreso: hai attaccato o lanciato un incantesimo prima che fosse chiaro se il mob ce l'aveva con te"
L.DEBUG_IGNORED_ODD = "Pull non appreso: poco plausibile (a meno di 3 m, o il mob stava correndo)"
L.DEBUG_IGNORED_SPAWN = "Pull non appreso: nessuno si è avvicinato appena prima (il mob potrebbe essere appena apparso o resettato)"
L.DEBUG_IGNORED_OUTLIER = "Pull non appreso: %s m è molto fuori dall'atteso (aggro di gruppo?)"
L.DEBUG_LEARNED_PULL = "Pull appreso: mob %+d, %s m"
L.DEBUG_LEARNED_NONPULL = "Non-pull appreso: il mob %+d è rimasto calmo a %s m, raggio ora %s m"
L.DEBUG_LOOT = "Bottino: %s, in più %s m (%d pull durante il bottino, usato da %d in poi)"
L.DEBUG_LEARNED_LOOT = "Pull durante il bottino appreso: mob %+d, %s m, extra ora %s m"
