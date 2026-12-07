-- Français. Les entrées manquantes retombent sur l'anglais (Locales\enUS.lua).

local _, ns = ...
if GetLocale() ~= "frFR" then
  return
end
local L = ns.L

L.ON = "activé"
L.OFF = "désactivé"
L.YES = "oui"
L.NO = "non"
L.ACTIVE = "active"
L.NOT_AVAILABLE = "indisponible"
L.FINE_INACTIVE = "indisponible ici (paliers de 5 mètres)"

L.STATUS = "%s, %d portées mesurables, distance fine : %s, estompage hors ligne de vue : %s, messages d'apprentissage : %s."
L.NOTHING_LEARNED = "Rien appris pour l'instant. Valeur de départ : %s m à niveau égal."
L.LEARNED_FROM = "Appris sur %d pulls : %s m à niveau égal, %s m par niveau d'écart."
L.LEARNED_EXTRA = "Utilise aussi %d non-pulls et %d pulls intégrés."
L.LEARNED_PULL = "Pull appris : monstre %+d niveaux, à %s m. Désormais %s m à niveau égal (sur %d pulls)."
L.LOOT_STATUS = "En fouillant, ouvrant ou récoltant : %s m de plus (sur %d pulls en fouillant, utilisé à partir de %d)."
L.LEARNED_LOOT = "Pull appris en fouillant : monstre %+d niveaux, à %s m. En fouillant, les barres ajoutent désormais %s m (sur %d pulls en fouillant)."

L.HELP = {
  "/pr  - ouvrir les options",
  "/pr on | off  - afficher ou masquer les barres",
  "/pr minimap  - afficher ou masquer le bouton de la minicarte",
  "/pr focus  - barres uniquement pour la cible et le survol (activé/désactivé)",
  "/pr sound  - son d'alerte quand une barre est pleine (activé/désactivé)",
  "/pr flash  - flash de l'écran quand une barre est pleine (activé/désactivé)",
  "/pr lead <mètres>  - la barre commence à se remplir autant de mètres avant le rayon (défaut 15)",
  "/pr size <nombre>  - taille de la barre, p. ex. 1.5 (défaut 1)",
  "/pr height <nombre>  - monter ou descendre la barre (défaut 6)",
  "/pr los  - estomper les barres des monstres cachés derrière un mur ou une colline (activé/désactivé)",
  "/pr messages  - message dans le chat pour chaque pull appris (activé/désactivé)",
  "/pr base <mètres>  - rayon de départ à niveau égal tant que peu a été appris (défaut 14)",
  "/pr export | import  - partager ce qui a été appris (collez les longs exports dans la fenêtre d'import)",
  "/pr forget  - oublier tout ce qui a été appris",
  "/pr reset  - réinitialiser les réglages (ce qui a été appris est conservé)",
  "/pr status  - afficher ce que PullRadar sait en ce moment",
  "/pr debug  - fenêtre de débogage pour votre cible (activé/désactivé)",
}
L.BARS_ON = "Barres activées."
L.BARS_OFF = "Barres désactivées."
L.MINIMAP_SHOWN = "Bouton de la minicarte affiché."
L.MINIMAP_HIDDEN = "Bouton de la minicarte masqué. Pour le récupérer : /pr minimap."
L.TOGGLED_FOCUS = "Cible et survol uniquement : %s"
L.TOGGLED_SOUND = "Son d'alerte : %s"
L.TOGGLED_FLASH = "Flash d'alerte : %s"
L.TOGGLED_DEBUG = "Fenêtre de débogage : %s"
L.LEAD_SET = "La barre commence maintenant à se remplir %s m avant le rayon."
L.LEAD_INVALID = "Indiquez un nombre entre 5 et 40, p. ex. /pr lead 15"
L.SIZE_SET = "Taille de la barre : %s"
L.SIZE_INVALID = "Indiquez un nombre entre 0.5 et 3, p. ex. /pr size 1.5"
L.HEIGHT_SET = "Hauteur de la barre : %s"
L.HEIGHT_INVALID = "Indiquez un nombre entre -50 et 100, p. ex. /pr height 10"
L.MESSAGES_SET = "Messages d'apprentissage : %s"
L.BASE_SET = "Valeur de départ : %s m à niveau égal."
L.BASE_INVALID = "Indiquez un nombre entre 5 et 45, p. ex. /pr base 14"
L.FORGOT = "Tout ce qui a été appris est oublié."
L.RESET_DONE = "Réglages réinitialisés. Ce qui a été appris est conservé."
L.UPDATE_AVAILABLE = "Une version plus récente de PullRadar est disponible (%s, vous avez %s). Mettez-la à jour via CurseForge."

L.EXPORT_TITLE = "Vos pulls appris. Ctrl+C pour copier."
L.IMPORT_TITLE = "Collez un export PullRadar avec Ctrl+V, puis cliquez sur Importer."
L.IMPORT_BUTTON = "Importer"
L.IMPORTED = "%d pulls et %d non-pulls importés."
L.IMPORT_INVALID = "Ce n'est pas un export PullRadar (il commence par PR1:)."
L.IMPORT_NOTHING_NEW = "Rien de nouveau : vous avez déjà tous ces pulls."
L.IMPORT_TOO_LONG = "C'est trop long pour la fenêtre de chat et risque d'être coupé. Collez-le plutôt dans cette fenêtre."

L.LOS_UNAVAILABLE = "Ce client n'a pas de réglage pour les noms cachés, l'estompage hors ligne de vue n'est donc pas disponible."
L.LOS_COMBAT = "Impossible de modifier ceci en combat. Réessayez après le combat."
L.LOS_ON = "Estompage hors ligne de vue activé : les monstres cachés derrière un mur ou une colline (vus de votre caméra) ont un nom et une barre estompés."
L.LOS_OFF = "Estompage hors ligne de vue désactivé."
L.LOS_FAILED = "Impossible de modifier le réglage."

L.SECTION_DISPLAY = "Affichage"
L.SECTION_WARNINGS = "Alertes"
L.SECTION_LEARNING = "Apprentissage"
L.SECTION_TROUBLESHOOTING = "Dépannage"
L.OPT_ENABLED = "Afficher les barres"
L.OPT_ENABLED_TIP = "Affiche au-dessus des noms ennemis une barre qui se remplit à mesure que vous approchez de leur rayon d'aggro."
L.OPT_FOCUS = "Cible et survol uniquement"
L.OPT_FOCUS_TIP = "Barres uniquement pour votre cible et le monstre sous la souris. Moins d'encombrement dans les zones chargées ; PullRadar mesure et apprend quand même sur tous les monstres."
L.OPT_LEAD = "Début du remplissage"
L.OPT_LEAD_TIP = "Nombre de mètres avant le rayon d'aggro où la barre commence à se remplir."
L.OPT_SIZE = "Taille de la barre"
L.OPT_SIZE_TIP = "Échelle de la barre."
L.OPT_HEIGHT = "Hauteur de la barre"
L.OPT_HEIGHT_TIP = "Distance de la barre au-dessus du nom, en pixels."
L.OPT_LOS = "Estomper les monstres cachés"
L.OPT_LOS_TIP = "Utilise un réglage du jeu qui estompe les noms (et les barres) des monstres cachés derrière un mur ou une colline, vus de votre caméra. Un addon ne peut pas savoir ce qu'un monstre voit vraiment : c'est une approximation."
L.OPT_MINIMAP = "Afficher le bouton de la minicarte"
L.OPT_MINIMAP_TIP = "Affiche le bouton PullRadar sur la minicarte. Clic gauche : options, clic droit : afficher ou masquer les barres, glisser pour le déplacer."
L.OPT_SOUND = "Son d'alerte"
L.OPT_SOUND_TIP = "Joue un son quand une barre est pleine, c'est-à-dire juste avant un pull. Au plus toutes les quelques secondes."
L.OPT_FLASH = "Flash de l'écran"
L.OPT_FLASH_TIP = "Fait brièvement clignoter les bords de l'écran en rouge quand une barre est pleine."
L.OPT_MESSAGES = "Message pour chaque pull appris"
L.OPT_MESSAGES_TIP = "Écrit une courte ligne dans le chat quand PullRadar apprend d'un pull."
L.OPT_BASE = "Rayon de départ"
L.OPT_BASE_TIP = "Rayon d'aggro à niveau égal utilisé tant que trop peu de pulls ont été appris."
L.OPT_EXPORT = "Exporter les pulls appris"
L.OPT_EXPORT_BUTTON = "Exporter"
L.OPT_EXPORT_TIP = "Affiche tout ce qui a été appris sur une ligne de texte à copier et partager."
L.OPT_IMPORT = "Importer des pulls"
L.OPT_IMPORT_BUTTON = "Importer"
L.OPT_IMPORT_TIP = "Ajoute à vos pulls ceux de l'export de quelqu'un d'autre."
L.OPT_FORGET = "Oublier les pulls appris"
L.OPT_FORGET_BUTTON = "Oublier"
L.OPT_FORGET_TIP = "Efface tout ce que PullRadar a appris et recommence de zéro."
L.OPT_FORGET_CONFIRM = "Oublier tout ce que PullRadar a appris ?"
L.OPT_RESET = "Réinitialiser les réglages"
L.OPT_RESET_BUTTON = "Réinitialiser"
L.OPT_RESET_TIP = "Remet tous les réglages par défaut. Ce qui a été appris est conservé."
L.OPT_DEBUG = "Fenêtre de débogage"
L.OPT_DEBUG_TIP = "Montre ce que PullRadar mesure et suppose pour votre cible, et pourquoi des pulls ont été appris ou non. Utile pour signaler un bug."
L.FORMAT_YARDS = "%d m"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "Cliquez pour ouvrir les options."

L.MINIMAP_LEFT = "Clic gauche : options"
L.MINIMAP_RIGHT = "Clic droit : afficher ou masquer les barres"
L.MINIMAP_DRAG = "Glisser : déplacer ce bouton"

L.DEBUG_TITLE = "débogage"
L.DEBUG_YOU = "Vous : en combat %s, camouflé %s, distance fine %s"
L.DEBUG_MODEL = "Modèle : %s m à niveau égal, %s m/niveau (%d pulls, %d non-pulls, %d intégrés)"
L.DEBUG_NO_TARGET = "Cible : aucune (ciblez un monstre rouge pour voir les détails)"
L.DEBUG_TARGET = "Cible : niveau %+d%s"
L.DEBUG_STEP = "Palier de portée : %s-%s m"
L.DEBUG_DISTANCE = "Distance : %s m (%s-%s), %s"
L.DEBUG_FINE = "fine"
L.DEBUG_STEPS = "paliers de 5 mètres"
L.DEBUG_TIMED = "paliers de 5 mètres + chronométrage"
L.DEBUG_TRACKING = "Candidats : %d, vitesse du monstre : %s m/s, redémarrages : %d"
L.DEBUG_RADIUS = "Rayon d'aggro : %s m, barre : %d%%"
L.DEBUG_RECENT = "Récent :"
L.DEBUG_IGNORED_COMBAT = "Pull non appris : vous étiez déjà en combat"
L.DEBUG_IGNORED_STEALTH = "Pull non appris : vous étiez camouflé"
L.DEBUG_IGNORED_ACTION = "Pull non appris : vous avez attaqué ou lancé un sort %.1f s avant"
L.DEBUG_IGNORED_UNMEASURED = "Pull non appris : le monstre n'avait pas été mesuré juste avant"
L.DEBUG_IGNORED_FAR = "Pull non appris : le monstre était hors de la portée mesurable"
L.DEBUG_IGNORED_LEVEL = "Pull non appris : niveau ??"
L.DEBUG_IGNORED_TARGET = "Pull non appris : le monstre s'en est pris à quelqu'un d'autre"
L.DEBUG_IGNORED_ACTED = "Pull non appris : vous avez attaqué ou lancé un sort avant de savoir si le monstre vous visait"
L.DEBUG_IGNORED_ODD = "Pull non appris : peu plausible (à moins de 3 m, ou le monstre courait)"
L.DEBUG_IGNORED_SPAWN = "Pull non appris : personne ne s'est rapproché juste avant (le monstre vient peut-être d'apparaître ou de se réinitialiser)"
L.DEBUG_IGNORED_OUTLIER = "Pull non appris : %s m est très éloigné (aggro de groupe ?)"
L.DEBUG_LEARNED_PULL = "Pull appris : monstre %+d, %s m"
L.DEBUG_LEARNED_NONPULL = "Non-pull appris : le monstre %+d est resté calme à %s m, rayon désormais %s m"
L.DEBUG_LOOT = "Fouille : %s, en plus %s m (%d pulls en fouillant, utilisé à partir de %d)"
L.DEBUG_LEARNED_LOOT = "Pull en fouillant appris : monstre %+d, %s m, supplément désormais %s m"
