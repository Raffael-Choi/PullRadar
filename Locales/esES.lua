-- Español (España y Latinoamérica). Las entradas que falten usan el inglés (Locales\enUS.lua).

local _, ns = ...
local locale = GetLocale()
if locale ~= "esES" and locale ~= "esMX" then
  return
end
local L = ns.L

L.ON = "activado"
L.OFF = "desactivado"
L.YES = "sí"
L.NO = "no"
L.ACTIVE = "activa"
L.NOT_AVAILABLE = "no disponible"
L.FINE_INACTIVE = "no disponible aquí (pasos de 5 metros)"

L.STATUS = "%s, %d alcances medibles, distancia fina: %s, atenuación sin línea de visión: %s, mensajes de aprendizaje: %s."
L.NOTHING_LEARNED = "Aún no se ha aprendido nada. Valor inicial: %s m al mismo nivel."
L.LEARNED_FROM = "Aprendido de %d pulls: %s m al mismo nivel, %s m por nivel de diferencia."
L.LEARNED_EXTRA = "También usa %d no-pulls y %d pulls integrados."
L.LEARNED_PULL = "Pull aprendido: enemigo %+d niveles, a %s m. Ahora %s m al mismo nivel (de %d pulls)."
L.LOOT_STATUS = "Al despojar, abrir o recolectar: %s m extra (de %d pulls al despojar, se usa a partir de %d)."
L.LEARNED_LOOT = "Pull aprendido al despojar: enemigo %+d niveles, a %s m. Al despojar, las barras añaden ahora %s m (de %d pulls al despojar)."

L.HELP = {
  "/pr  - abrir las opciones",
  "/pr on | off  - mostrar u ocultar las barras",
  "/pr minimap  - mostrar u ocultar el botón del minimapa",
  "/pr focus  - barras solo para tu objetivo y el enemigo bajo el ratón (activar/desactivar)",
  "/pr sound  - sonido de aviso cuando una barra se llena (activar/desactivar)",
  "/pr flash  - destello en pantalla cuando una barra se llena (activar/desactivar)",
  "/pr lead <metros>  - la barra empieza a llenarse estos metros antes del radio (por defecto 15)",
  "/pr size <número>  - tamaño de la barra, p. ej. 1.5 (por defecto 1)",
  "/pr height <número>  - subir o bajar la barra (por defecto 6)",
  "/pr los  - atenuar las barras de enemigos ocultos tras muros o colinas (activar/desactivar)",
  "/pr messages  - mensaje en el chat por cada pull aprendido (activar/desactivar)",
  "/pr base <metros>  - radio inicial al mismo nivel mientras se ha aprendido poco (por defecto 14)",
  "/pr export | import  - compartir lo aprendido (pega las exportaciones largas en la ventana de importar)",
  "/pr forget  - olvidar todo lo aprendido",
  "/pr reset  - restablecer los ajustes (lo aprendido se conserva)",
  "/pr status  - mostrar lo que PullRadar sabe ahora mismo",
  "/pr debug  - ventana de depuración para tu objetivo (activar/desactivar)",
}
L.BARS_ON = "Barras activadas."
L.BARS_OFF = "Barras desactivadas."
L.MINIMAP_SHOWN = "Botón del minimapa visible."
L.MINIMAP_HIDDEN = "Botón del minimapa oculto. Recupéralo con /pr minimap."
L.TOGGLED_FOCUS = "Solo objetivo y ratón: %s"
L.TOGGLED_SOUND = "Sonido de aviso: %s"
L.TOGGLED_FLASH = "Destello de aviso: %s"
L.TOGGLED_DEBUG = "Ventana de depuración: %s"
L.LEAD_SET = "Ahora la barra empieza a llenarse %s m antes del radio."
L.LEAD_INVALID = "Indica un número de 5 a 40, p. ej. /pr lead 15"
L.SIZE_SET = "Tamaño de la barra: %s"
L.SIZE_INVALID = "Indica un número de 0.5 a 3, p. ej. /pr size 1.5"
L.HEIGHT_SET = "Altura de la barra: %s"
L.HEIGHT_INVALID = "Indica un número de -50 a 100, p. ej. /pr height 10"
L.MESSAGES_SET = "Mensajes de aprendizaje: %s"
L.BASE_SET = "Valor inicial: %s m al mismo nivel."
L.BASE_INVALID = "Indica un número de 5 a 45, p. ej. /pr base 14"
L.FORGOT = "Se ha olvidado todo lo aprendido."
L.RESET_DONE = "Ajustes restablecidos. Lo aprendido se conserva."
L.UPDATE_AVAILABLE = "Hay una versión más nueva de PullRadar (%s, tienes la %s). Actualízala con CurseForge."

L.EXPORT_TITLE = "Tus pulls aprendidos. Pulsa Ctrl+C para copiar."
L.IMPORT_TITLE = "Pega una exportación de PullRadar con Ctrl+V y haz clic en Importar."
L.IMPORT_BUTTON = "Importar"
L.IMPORTED = "Importados %d pulls y %d no-pulls."
L.IMPORT_INVALID = "Eso no es una exportación de PullRadar (empieza por PR1:)."
L.IMPORT_NOTHING_NEW = "Nada nuevo: ya tienes todos estos pulls."
L.IMPORT_TOO_LONG = "Es demasiado largo para el chat y podría estar cortado. Pégalo en esta ventana."

L.LOS_UNAVAILABLE = "Este cliente no tiene un ajuste para placas de nombre ocultas, así que la atenuación sin línea de visión no está disponible."
L.LOS_COMBAT = "No se puede cambiar en combate. Inténtalo de nuevo después."
L.LOS_ON = "Atenuación sin línea de visión activada: los enemigos ocultos tras muros o colinas (vistos desde tu cámara) tienen la placa de nombre y la barra atenuadas."
L.LOS_OFF = "Atenuación sin línea de visión desactivada."
L.LOS_FAILED = "No se pudo cambiar el ajuste."

L.SECTION_DISPLAY = "Visualización"
L.SECTION_WARNINGS = "Avisos"
L.SECTION_LEARNING = "Aprendizaje"
L.SECTION_TROUBLESHOOTING = "Solución de problemas"
L.OPT_ENABLED = "Mostrar barras"
L.OPT_ENABLED_TIP = "Muestra sobre las placas de nombre enemigas una barra que se llena a medida que te acercas a su radio de agro."
L.OPT_FOCUS = "Solo objetivo y ratón"
L.OPT_FOCUS_TIP = "Barras solo para tu objetivo y el enemigo bajo el ratón. Menos ruido en zonas concurridas; PullRadar sigue midiendo y aprendiendo de todos los enemigos."
L.OPT_LEAD = "Empezar a llenar"
L.OPT_LEAD_TIP = "Cuántos metros antes del radio de agro empieza a llenarse la barra."
L.OPT_SIZE = "Tamaño de la barra"
L.OPT_SIZE_TIP = "Escala de la barra."
L.OPT_HEIGHT = "Altura de la barra"
L.OPT_HEIGHT_TIP = "Distancia de la barra sobre la placa de nombre, en píxeles."
L.OPT_LOS = "Atenuar enemigos ocultos"
L.OPT_LOS_TIP = "Usa un ajuste propio de WoW que atenúa las placas de nombre (y las barras) de enemigos ocultos tras muros o colinas, vistos desde tu cámara. Un addon no puede saber qué ve realmente un enemigo, así que es una aproximación."
L.OPT_MINIMAP = "Mostrar botón del minimapa"
L.OPT_MINIMAP_TIP = "Muestra el botón de PullRadar en el minimapa. Clic izquierdo: opciones; clic derecho: mostrar u ocultar barras; arrástralo para moverlo."
L.OPT_SOUND = "Sonido de aviso"
L.OPT_SOUND_TIP = "Reproduce un sonido cuando una barra se llena, es decir, justo antes de hacer pull. Como mucho cada pocos segundos."
L.OPT_FLASH = "Destello en pantalla"
L.OPT_FLASH_TIP = "Hace destellar brevemente en rojo los bordes de la pantalla cuando una barra se llena."
L.OPT_MESSAGES = "Mensaje por cada pull aprendido"
L.OPT_MESSAGES_TIP = "Escribe una línea breve en el chat cuando PullRadar aprende de un pull."
L.OPT_BASE = "Radio inicial"
L.OPT_BASE_TIP = "Radio de agro al mismo nivel que se usa hasta aprender suficientes pulls."
L.OPT_EXPORT = "Exportar pulls aprendidos"
L.OPT_EXPORT_BUTTON = "Exportar"
L.OPT_EXPORT_TIP = "Muestra todo lo aprendido como una línea de texto para copiar y compartir."
L.OPT_IMPORT = "Importar pulls"
L.OPT_IMPORT_BUTTON = "Importar"
L.OPT_IMPORT_TIP = "Añade a los tuyos los pulls de la exportación de otra persona."
L.OPT_FORGET = "Olvidar pulls aprendidos"
L.OPT_FORGET_BUTTON = "Olvidar"
L.OPT_FORGET_TIP = "Borra todo lo que PullRadar ha aprendido y empieza de nuevo."
L.OPT_FORGET_CONFIRM = "¿Olvidar todo lo que PullRadar ha aprendido?"
L.OPT_RESET = "Restablecer ajustes"
L.OPT_RESET_BUTTON = "Restablecer"
L.OPT_RESET_TIP = "Devuelve todos los ajustes a sus valores por defecto. Lo aprendido se conserva."
L.OPT_DEBUG = "Ventana de depuración"
L.OPT_DEBUG_TIP = "Muestra lo que PullRadar mide y supone sobre tu objetivo, y por qué se aprendieron o no los pulls. Útil para informar de errores."
L.FORMAT_YARDS = "%d m"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "Haz clic para abrir las opciones."

L.MINIMAP_LEFT = "Clic izquierdo: opciones"
L.MINIMAP_RIGHT = "Clic derecho: mostrar u ocultar barras"
L.MINIMAP_DRAG = "Arrastrar: mover este botón"

L.DEBUG_TITLE = "depuración"
L.DEBUG_YOU = "Tú: en combate %s, en sigilo %s, distancia fina %s"
L.DEBUG_MODEL = "Modelo: %s m al mismo nivel, %s m/nivel (%d pulls, %d no-pulls, %d integrados)"
L.DEBUG_NO_TARGET = "Objetivo: ninguno (selecciona un enemigo rojo para ver detalles)"
L.DEBUG_TARGET = "Objetivo: nivel %+d%s"
L.DEBUG_STEP = "Paso de alcance: %s-%s m"
L.DEBUG_DISTANCE = "Distancia: %s m (%s-%s), %s"
L.DEBUG_FINE = "fina"
L.DEBUG_STEPS = "pasos de 5 metros"
L.DEBUG_TIMED = "pasos de 5 metros + tiempos"
L.DEBUG_TRACKING = "Candidatos: %d, velocidad del enemigo: %s m/s, reinicios: %d"
L.DEBUG_RADIUS = "Radio de agro: %s m, barra: %d%%"
L.DEBUG_RECENT = "Reciente:"
L.DEBUG_IGNORED_COMBAT = "Pull no aprendido: ya estabas en combate"
L.DEBUG_IGNORED_STEALTH = "Pull no aprendido: estabas en sigilo"
L.DEBUG_IGNORED_ACTION = "Pull no aprendido: atacaste o lanzaste un hechizo %.1f s antes"
L.DEBUG_IGNORED_UNMEASURED = "Pull no aprendido: el enemigo no se midió justo antes"
L.DEBUG_IGNORED_FAR = "Pull no aprendido: el enemigo estaba fuera del alcance medible"
L.DEBUG_IGNORED_LEVEL = "Pull no aprendido: nivel ??"
L.DEBUG_IGNORED_TARGET = "Pull no aprendido: el enemigo fue a por otra persona"
L.DEBUG_IGNORED_ACTED = "Pull no aprendido: atacaste o lanzaste un hechizo antes de saber si el enemigo iba a por ti"
L.DEBUG_IGNORED_ODD = "Pull no aprendido: poco plausible (a menos de 3 m, o el enemigo iba corriendo)"
L.DEBUG_IGNORED_SPAWN = "Pull no aprendido: nadie se acercó justo antes (puede que el enemigo acabe de aparecer o reiniciarse)"
L.DEBUG_IGNORED_OUTLIER = "Pull no aprendido: %s m está muy lejos de lo esperado (¿agro de grupo?)"
L.DEBUG_LEARNED_PULL = "Pull aprendido: enemigo %+d, %s m"
L.DEBUG_LEARNED_NONPULL = "No-pull aprendido: el enemigo %+d siguió tranquilo a %s m, radio ahora %s m"
L.DEBUG_LOOT = "Despojando: %s, extra %s m (%d pulls al despojar, se usa a partir de %d)"
L.DEBUG_LEARNED_LOOT = "Pull al despojar aprendido: enemigo %+d, %s m, extra ahora %s m"
