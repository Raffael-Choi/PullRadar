-- Deutsch. Fehlende Einträge fallen auf Englisch zurück (Locales\enUS.lua).

local _, ns = ...
if GetLocale() ~= "deDE" then
  return
end
local L = ns.L

-- General
L.ON = "an"
L.OFF = "aus"
L.YES = "ja"
L.NO = "nein"
L.ACTIVE = "aktiv"
L.NOT_AVAILABLE = "nicht verfügbar"
L.FINE_INACTIVE = "hier nicht verfügbar (5-Meter-Schritte)"

-- Status
L.STATUS = "%s, %d Reichweiten messbar, Feinabstand: %s, Sichtlinien-Ausblendung: %s, Lernmeldungen: %s."
L.NOTHING_LEARNED = "Noch nichts gelernt. Startwert: %s m bei gleichem Level."
L.LEARNED_FROM = "Gelernt aus %d Pulls: %s m bei gleichem Level, %s m pro Level Unterschied."
L.LEARNED_EXTRA = "Außerdem genutzt: %d Nicht-Pulls, %d Vorbeiläufe und %d eingebaute Pulls."
L.STEALTH_STATUS = "Beim Schleichen: %d%% des normalen Radius (aus %d Schleich-Pulls, genutzt ab %d)."
L.LINK_STATUS = "Geschätzter Hilferadius von %s m aus %d beobachteten Nachbarmobs."
L.LEARNED_PULL = "Pull gelernt: Mob %+d Level, %s m entfernt. Jetzt %s m bei gleichem Level (aus %d Pulls)."
L.LOOT_STATUS = "Beim Plündern, Öffnen oder Sammeln: %s m zusätzlich (aus %d Plünder-Pulls, genutzt ab %d)."
L.LEARNED_LOOT = "Pull beim Plündern gelernt: Mob %+d Level, %s m entfernt. Beim Plündern rechnen die Balken jetzt %s m dazu (aus %d Plünder-Pulls)."
L.LEARNED_STEALTH = "Pull beim Schleichen gelernt: Mob %+d Level, %s m entfernt. Beim Schleichen rechnen die Balken jetzt mit %d%% des normalen Radius (aus %d Schleich-Pulls)."

-- Commands
L.HELP = {
  "/pr  - Optionen öffnen",
  "/pr on | off  - Balken ein- oder ausblenden",
  "/pr minimap  - Minimap-Button ein- oder ausblenden",
  "/pr focus  - Balken nur für Ziel und Mouseover (an/aus)",
  "/pr chain  - zeigt, wie viele andere mit einem Mob mitkommen (an/aus)",
  "/pr sound  - Warnton, wenn ein Balken voll wird (an/aus)",
  "/pr flash  - Bildschirmblinken, wenn ein Balken voll wird (an/aus)",
  "/pr colors  - Farben für Farbenblinde (an/aus)",
  "/pr hud  - Zusatzbalken an fester Stelle für den gefährlichsten Mob (an/aus)",
  "/pr move  - Zusatzbalken verschieben (an/aus)",
  "/pr lead <Meter>  - so viele Meter vor dem Radius beginnt der Balken sich zu füllen (Standard 15)",
  "/pr size <Zahl>  - Balkengröße, z. B. 1.5 (Standard 1)",
  "/pr height <Zahl>  - Balken höher oder tiefer setzen (Standard 6)",
  "/pr los  - Balken von Mobs hinter Wänden oder Hügeln verblassen lassen (an/aus)",
  "/pr messages  - Chatmeldung bei jedem gelernten Pull (an/aus)",
  "/pr base <Meter>  - Startradius bei gleichem Level, solange wenig gelernt ist (Standard 14)",
  "/pr export | import  - Gelerntes teilen (lange Exporte ins Import-Fenster einfügen)",
  "/pr forget  - alles Gelernte vergessen",
  "/pr reset  - Einstellungen zurücksetzen (Gelerntes bleibt)",
  "/pr status  - zeigen, was PullRadar gerade weiß",
  "/pr debug  - Debug-Fenster für dein Ziel (an/aus)",
}
L.BARS_ON = "Balken an."
L.BARS_OFF = "Balken aus."
L.MINIMAP_SHOWN = "Minimap-Button eingeblendet."
L.MINIMAP_HIDDEN = "Minimap-Button ausgeblendet. Zurückholen mit /pr minimap."
L.TOGGLED_FOCUS = "Nur Ziel und Mouseover: %s"
L.TOGGLED_CHAIN = "Mitkommende Mobs: %s"
L.TOGGLED_SOUND = "Warnton: %s"
L.TOGGLED_FLASH = "Bildschirmblinken: %s"
L.TOGGLED_COLORS = "Farben für Farbenblinde: %s"
L.TOGGLED_HUD = "Zusatzbalken: %s"
L.MOVE_ON = "Zieh den Zusatzbalken an die gewünschte Stelle. Wenn du fertig bist, gib noch einmal /pr move ein."
L.MOVE_OFF = "Der Zusatzbalken bleibt jetzt, wo er ist."
L.MOVE_NOTHING = "Schalte zuerst den Zusatzbalken ein (/pr hud)."
L.MOVE_HERE = "Ziehen zum Verschieben"
L.TOGGLED_DEBUG = "Debug-Fenster: %s"
L.LEAD_SET = "Der Balken füllt sich jetzt ab %s m vor dem Radius."
L.LEAD_INVALID = "Bitte eine Zahl von 5 bis 40 angeben, z. B. /pr lead 15"
L.SIZE_SET = "Balkengröße: %s"
L.SIZE_INVALID = "Bitte eine Zahl von 0.5 bis 3 angeben, z. B. /pr size 1.5"
L.HEIGHT_SET = "Balkenhöhe: %s"
L.HEIGHT_INVALID = "Bitte eine Zahl von -50 bis 100 angeben, z. B. /pr height 10"
L.MESSAGES_SET = "Lernmeldungen: %s"
L.BASE_SET = "Startwert: %s m bei gleichem Level."
L.BASE_INVALID = "Bitte eine Zahl von 5 bis 45 angeben, z. B. /pr base 14"
L.FORGOT = "Alles Gelernte vergessen."
L.RESET_DONE = "Einstellungen zurückgesetzt. Gelerntes bleibt erhalten."
L.UPDATE_AVAILABLE = "Es gibt eine neuere PullRadar-Version (%s, du hast %s). Aktualisiere sie über CurseForge."

-- Export and import
L.EXPORT_TITLE = "Deine gelernten Pulls. Mit Strg+C kopieren."
L.IMPORT_TITLE = "PullRadar-Export mit Strg+V einfügen, dann auf Importieren klicken."
L.IMPORT_BUTTON = "Importieren"
L.IMPORTED = "%d Pulls und %d Nicht-Pulls importiert."
L.DUNGEON_PROFILE = "Dungeon-Profil"
L.DEBUG_MULTIPLE = "Mehrere Mobs gleichzeitig im Kampf. Radius unverändert."
L.IMPORT_FULL = "Der Import würde gespeicherte Daten verdrängen. Nichts importiert."
L.IMPORT_EXTRA = "%d weitere Beobachtungen importiert."
L.IMPORT_INVALID = "Ungültiger oder unvollständiger PullRadar-Export (PR1 / PR2)."
L.IMPORT_NOTHING_NEW = "Nichts Neues: Diese Pulls hast du schon alle."
L.IMPORT_TOO_LONG = "Das ist zu lang für das Chatfenster und könnte abgeschnitten sein. Bitte hier im Fenster einfügen."

-- Line of sight
L.LOS_UNAVAILABLE = "Dieser Client hat keine Einstellung für verdeckte Namensplaketten, daher ist die Sichtlinien-Ausblendung nicht verfügbar."
L.LOS_COMBAT = "Im Kampf nicht änderbar. Bitte nach dem Kampf noch einmal versuchen."
L.LOS_ON = "Sichtlinien-Ausblendung an: Mobs hinter Wänden oder Hügeln (aus Sicht deiner Kamera) bekommen eine blasse Namensplakette und einen blassen Balken."
L.LOS_OFF = "Sichtlinien-Ausblendung aus."
L.LOS_FAILED = "Die Einstellung konnte nicht geändert werden."

-- Options panel
L.SECTION_DISPLAY = "Anzeige"
L.SECTION_WARNINGS = "Warnungen"
L.SECTION_WINDOWS = "Zusatzbalken"
L.SECTION_LEARNING = "Lernen"
L.TAB_OVERVIEW = "Übersicht"
L.TAB_BARS = "Balken"
L.SECTION_GENERAL = "Allgemein"
L.TILE_RADIUS = "Meter bei gleichem Level"
L.TILE_PER_LEVEL = "Meter pro Level"
L.TILE_PULLS = "gelernte Pulls"
L.TILE_PASSES = "Vorbeiläufe"
L.CHART_TITLE = "Aggroradius nach Levelunterschied"
L.CHART_NOTE = "Hell: aus deinen eigenen Pulls"
L.RECENT_TITLE = "Zuletzt gelernte Pulls"
L.RECENT_NONE = "Noch nichts. Lass ein paar Mobs auf dich aufmerksam werden."
L.PREVIEW = "Vorschau"
L.OPT_TEST = "Warnung ausprobieren"
L.OPT_TEST_BUTTON = "Testen"
L.OPT_TEST_TIP = "Spielt Ton und Blinken einmal ab."
L.OPT_OPEN = "PullRadar-Optionen"
L.OPT_OPEN_BUTTON = "Öffnen"
L.OPT_COMMANDS = "Chatbefehle"
L.OPT_COMMANDS_BUTTON = "Anzeigen"
L.OPT_COMMANDS_TIP = "Listet alle Befehle im Chatfenster auf."
L.OPT_ENABLED = "Balken anzeigen"
L.OPT_ENABLED_TIP = "Zeigt über feindlichen Namensplaketten einen Balken, der sich füllt, je näher du ihrem Aggroradius kommst."
L.OPT_FOCUS = "Nur Ziel und Mouseover"
L.OPT_FOCUS_TIP = "Balken nur für dein Ziel und den Mob unter der Maus. Weniger Unruhe in vollen Gebieten; PullRadar misst und lernt trotzdem an allen Mobs."
L.OPT_LINKS = "Zeigen, wer mitkommt"
L.OPT_LINKS_TIP = "„+2“ warnt vor zwei weiteren Gegnern. Eine goldene Kette markiert eine Dungeongruppe, die wiederholt gemeinsam gepullt wurde. Im Freien zählen auch Patrouillen. Bestätigte NPC-Begleiter zählen in jeder Entfernung."
L.OPT_COLORS = "Farben für Farbenblinde"
L.OPT_COLORS_TIP = "Blau, Weiß und Orange statt Grün, Gelb und Rot."
L.OPT_LEAD = "Füllen ab"
L.OPT_LEAD_TIP = "So viele Meter vor dem Aggroradius beginnt der Balken sich zu füllen."
L.OPT_TEXTURE = "Textur"
L.OPT_TEXTURE_TIP = "Das Aussehen der Füllung. Texturen aus deinen anderen Addons, etwa Details, stehen auch in der Liste."
L.OPT_BORDER = "Rahmen"
L.OPT_BORDER_TIP = "Der Rahmen um die Balken."
L.BORDER_WOW = "WoW"
L.BORDER_THIN = "Dünn"
L.BORDER_NONE = "Keiner"
L.OPT_LENGTH = "Balkenbreite"
L.OPT_LENGTH_TIP = "Breite der Balken über Namensplaketten, in Pixeln."
L.OPT_THICKNESS = "Balkendicke"
L.OPT_THICKNESS_TIP = "Dicke der Balken über Namensplaketten, in Pixeln."
L.OPT_YARDS = "Meter anzeigen"
L.OPT_YARDS_TIP = "Neben dem Balken: wie viele Meter es noch sind, bis der Mob angreift."
L.OPT_SIZE = "Balkengröße"
L.OPT_SIZE_TIP = "Skalierung des Balkens."
L.OPT_HEIGHT = "Balkenhöhe"
L.OPT_HEIGHT_TIP = "Abstand des Balkens über der Namensplakette, in Pixeln."
L.OPT_LOS = "Verdeckte Mobs verblassen"
L.OPT_LOS_TIP = "Nutzt eine WoW-eigene Einstellung, die Namensplaketten (und Balken) von Mobs hinter Wänden oder Hügeln aus Sicht deiner Kamera verblassen lässt. Addons können nicht wissen, was ein Mob wirklich sieht, daher ist das eine Annäherung."
L.OPT_MINIMAP = "Minimap-Button anzeigen"
L.OPT_MINIMAP_TIP = "Zeigt den PullRadar-Button an der Minimap. Linksklick öffnet die Optionen, Rechtsklick blendet die Balken ein oder aus, Ziehen verschiebt ihn."
L.OPT_SOUND = "Warnton"
L.OPT_SOUND_TIP = "Spielt einen Ton, wenn ein Balken voll wird, also kurz bevor du pullst. Höchstens alle paar Sekunden."
L.OPT_FLASH = "Bildschirmblinken"
L.OPT_FLASH_TIP = "Lässt die Bildschirmränder kurz rot aufblinken, wenn ein Balken voll wird."
L.OPT_HUD = "Zusatzbalken für den gefährlichsten Mob"
L.OPT_HUD_TIP = "Ein größerer Balken an einer festen Stelle auf dem Bildschirm, für den Mob, der am ehesten angreift. Er zeigt auch seinen Namen und wie viele Meter noch fehlen, bis der Balken voll ist."
L.OPT_MOVE = "Zusatzbalken verschieben"
L.OPT_MOVE_BUTTON = "Verschieben"
L.OPT_MOVE_TIP = "Zieh ihn mit der Maus; klicke noch einmal, wenn du fertig bist. Entspricht /pr move."
L.OPT_MESSAGES = "Chatmeldung pro gelerntem Pull"
L.OPT_MESSAGES_TIP = "Schreibt eine kurze Chatzeile, wenn PullRadar aus einem Pull gelernt hat."
L.OPT_BASE = "Startradius"
L.OPT_BASE_TIP = "Aggroradius bei gleichem Level, der gilt, bis genug Pulls gelernt sind."
L.OPT_EXPORT = "Gelernte Pulls exportieren"
L.OPT_EXPORT_BUTTON = "Exportieren"
L.OPT_EXPORT_TIP = "Zeigt alles Gelernte als eine Textzeile zum Kopieren und Teilen."
L.OPT_IMPORT = "Pulls importieren"
L.OPT_IMPORT_BUTTON = "Importieren"
L.OPT_IMPORT_TIP = "Fügt die Pulls aus dem Export von jemand anderem zu deinen hinzu."
L.OPT_FORGET = "Gelernte Pulls vergessen"
L.OPT_FORGET_BUTTON = "Vergessen"
L.OPT_FORGET_TIP = "Löscht alles, was PullRadar gelernt hat, und fängt neu an."
L.OPT_FORGET_CONFIRM = "Alles vergessen, was PullRadar gelernt hat?"
L.OPT_RESET = "Einstellungen zurücksetzen"
L.OPT_RESET_BUTTON = "Zurücksetzen"
L.OPT_RESET_TIP = "Setzt alle Einstellungen auf die Standardwerte zurück. Gelerntes bleibt erhalten."
L.OPT_DEBUG = "Debug-Fenster"
L.OPT_DEBUG_TIP = "Zeigt, was PullRadar über dein Ziel misst und annimmt und warum Pulls gelernt wurden oder nicht. Hilfreich für Fehlermeldungen."
L.FORMAT_YARDS = "%d m"
L.FORMAT_SCALE = "%.1fx"

-- Addon compartment (minimap addon menu)
L.COMPARTMENT_CLICK = "Klicken, um die Optionen zu öffnen."

-- Minimap button tooltip
L.MINIMAP_LEFT = "Linksklick: Optionen"
L.MINIMAP_RIGHT = "Rechtsklick: Balken ein- oder ausblenden"
L.MINIMAP_DRAG = "Ziehen: Button verschieben"

-- Debug window
L.DEBUG_TITLE = "Debug"
L.DEBUG_YOU = "Du: im Kampf %s, getarnt %s, Feinabstand %s"
L.DEBUG_MODEL = "Modell: %s m bei gleichem Level, %s m/Level (%d Pulls, %d Nicht-Pulls, %d Vorbeiläufe, %d eingebaut)"
L.DEBUG_NO_TARGET = "Ziel: keins (ziele einen roten Mob an, um Details zu sehen)"
L.DEBUG_TARGET = "Ziel: Level %+d%s"
L.DEBUG_STEP = "Reichweitenschritt: %s-%s m"
L.DEBUG_DISTANCE = "Abstand: %s m (%s-%s), %s"
L.DEBUG_FINE = "fein"
L.DEBUG_STEPS = "5-Meter-Schritte"
L.DEBUG_TIMED = "5-Meter-Schritte + Timing"
L.DEBUG_TRACKING = "Kandidaten: %d, Mob-Tempo: %s m/s, Neustarts: %d"
L.DEBUG_RADIUS = "Aggroradius: %s m, Balken voll ab %s m, Balken: %d%%"
L.DEBUG_RECENT = "Zuletzt:"
L.DEBUG_IGNORED_COMBAT = "Pull nicht gelernt: du warst schon im Kampf"
L.DEBUG_IGNORED_STEALTH = "Pull nicht gelernt: du warst getarnt"
L.DEBUG_IGNORED_ACTION = "Pull nicht gelernt: du hast %.1f s vorher angegriffen oder gezaubert"
L.DEBUG_IGNORED_UNMEASURED = "Pull nicht gelernt: der Mob wurde kurz vorher nicht gemessen"
L.DEBUG_IGNORED_FAR = "Pull nicht gelernt: der Mob war außerhalb der messbaren Reichweite"
L.DEBUG_IGNORED_LEVEL = "Pull nicht gelernt: Level ??"
L.DEBUG_IGNORED_TARGET = "Pull nicht gelernt: der Mob ging auf jemand anderen"
L.DEBUG_IGNORED_ACTED = "Pull nicht gelernt: du hast angegriffen oder gezaubert, bevor klar war, dass der Mob hinter dir her war"
L.DEBUG_IGNORED_ODD = "Pull nicht gelernt: unplausibel (näher als 3 m oder der Mob ist gerannt)"
L.DEBUG_IGNORED_SPAWN = "Pull nicht gelernt: kurz vorher hat sich niemand genähert (der Mob ist evtl. gerade gespawnt oder zurückgesetzt)"
L.DEBUG_IGNORED_OUTLIER = "Pull nicht gelernt: %s m liegt weit daneben (Gruppen-Aggro?)"
L.DEBUG_LEARNED_PULL = "Pull gelernt: Mob %+d, %s m"
L.DEBUG_LEARNED_NONPULL = "Nicht-Pull gelernt: Mob %+d blieb bei %s m ruhig, Radius jetzt %s m"
L.DEBUG_LOOT = "Plündern: %s, zusätzlich %s m (%d Plünder-Pulls, genutzt ab %d)"
L.DEBUG_STEALTH = "Schleichen: %d%% des Radius (%d Schleich-Pulls, genutzt ab %d)"
L.DEBUG_LINKS = "Hilfe im Umkreis von %s m · %s"
L.DEBUG_BOUND = "fest verbunden"
L.DEBUG_PATROL = "Patrouille +%d"
L.PACK_HISTORY = "Frühere Pulls"
L.PACK_STATIC = "Feste Gruppe %d/100"
L.PACK_MOTION = "Gemeinsame Bewegung"
L.PACK_CLUSTER = "Enge Gruppe"
L.DEBUG_LEARNED_LOOT = "Plünder-Pull gelernt: Mob %+d, %s m, Zuschlag jetzt %s m"
L.DEBUG_LEARNED_STEALTH = "Schleich-Pull gelernt: Mob %+d, %s m, jetzt %d%% des Radius"
L.DEBUG_CAME = "Kam mit: %s, %s m vom gepullten Mob"
