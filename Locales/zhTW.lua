-- 繁體中文。缺少的項目會顯示英文（Locales\enUS.lua）。

local _, ns = ...
if GetLocale() ~= "zhTW" then
  return
end
local L = ns.L

L.ON = "開啟"
L.OFF = "關閉"
L.YES = "是"
L.NO = "否"
L.ACTIVE = "已啟用"
L.NOT_AVAILABLE = "無法使用"
L.FINE_INACTIVE = "此處無法使用（5碼級距）"

L.STATUS = "%s，可測距離 %d 段，精確距離：%s，視線外淡化：%s，學習訊息：%s。"
L.NOTHING_LEARNED = "尚未學習。初始值：同等級時 %s 碼。"
L.LEARNED_FROM = "已從 %d 次拉怪中學習：同等級時 %s 碼，每差一級 %s 碼。"
L.LEARNED_EXTRA = "另外使用了 %d 筆未拉怪紀錄和 %d 筆內建拉怪資料。"
L.LEARNED_PULL = "已學習一次拉怪：怪物 %+d 級，距離 %s 碼。現在同等級時為 %s 碼（依據 %d 次拉怪）。"
L.LOOT_STATUS = "拾取、開啟或採集時：額外 %s 碼（依據 %d 次拾取時拉怪，滿 %d 次後啟用）。"
L.LEARNED_LOOT = "已學習一次拾取時拉怪：怪物 %+d 級，距離 %s 碼。拾取時進度條現在額外增加 %s 碼（依據 %d 次拾取時拉怪）。"

L.HELP = {
  "/pr  - 開啟設定",
  "/pr on | off  - 顯示或隱藏進度條",
  "/pr minimap  - 顯示或隱藏小地圖按鈕",
  "/pr focus  - 只為目標和滑鼠指向的怪物顯示進度條（開/關）",
  "/pr sound  - 進度條填滿時播放警告音（開/關）",
  "/pr flash  - 進度條填滿時畫面閃爍（開/關）",
  "/pr lead <碼>  - 在仇恨範圍之外多少碼開始填充進度條（預設 15）",
  "/pr size <數字>  - 進度條大小，例如 1.5（預設 1）",
  "/pr height <數字>  - 上下移動進度條（預設 6）",
  "/pr los  - 淡化牆壁或山丘後怪物的進度條（開/關）",
  "/pr messages  - 每學習一次拉怪就發一則聊天訊息（開/關）",
  "/pr base <碼>  - 學習較少時同等級的初始範圍（預設 14）",
  "/pr export | import  - 分享學習資料（較長的匯出請貼到匯入視窗）",
  "/pr forget  - 忘記所有學習資料",
  "/pr reset  - 重設設定（保留學習資料）",
  "/pr status  - 顯示 PullRadar 目前掌握的資訊",
  "/pr debug  - 目標的除錯視窗（開/關）",
}
L.BARS_ON = "進度條已開啟。"
L.BARS_OFF = "進度條已關閉。"
L.MINIMAP_SHOWN = "已顯示小地圖按鈕。"
L.MINIMAP_HIDDEN = "已隱藏小地圖按鈕。輸入 /pr minimap 可恢復。"
L.TOGGLED_FOCUS = "僅目標和滑鼠指向：%s"
L.TOGGLED_SOUND = "警告音：%s"
L.TOGGLED_FLASH = "警告閃爍：%s"
L.TOGGLED_DEBUG = "除錯視窗：%s"
L.LEAD_SET = "進度條現在會在仇恨範圍之外 %s 碼開始填充。"
L.LEAD_INVALID = "請輸入 5 到 40 之間的數字，例如 /pr lead 15"
L.SIZE_SET = "進度條大小：%s"
L.SIZE_INVALID = "請輸入 0.5 到 3 之間的數字，例如 /pr size 1.5"
L.HEIGHT_SET = "進度條高度：%s"
L.HEIGHT_INVALID = "請輸入 -50 到 100 之間的數字，例如 /pr height 10"
L.MESSAGES_SET = "學習訊息：%s"
L.BASE_SET = "初始值：同等級時 %s 碼。"
L.BASE_INVALID = "請輸入 5 到 45 之間的數字，例如 /pr base 14"
L.FORGOT = "已忘記所有學習資料。"
L.RESET_DONE = "設定已重設。學習資料已保留。"
L.UPDATE_AVAILABLE = "PullRadar 有新版本（%s，你的是 %s）。請透過 CurseForge 更新。"

L.EXPORT_TITLE = "你的拉怪學習資料。按 Ctrl+C 複製。"
L.IMPORT_TITLE = "按 Ctrl+V 貼上 PullRadar 匯出資料，然後點擊匯入。"
L.IMPORT_BUTTON = "匯入"
L.IMPORTED = "已匯入 %d 筆拉怪和 %d 筆未拉怪紀錄。"
L.IMPORT_INVALID = "這不是 PullRadar 匯出資料（應以 PR1: 開頭）。"
L.IMPORT_NOTHING_NEW = "沒有新內容：這些拉怪紀錄你都已經有了。"
L.IMPORT_TOO_LONG = "內容太長，聊天框可能會截斷。請貼到這個視窗中。"

L.LOS_UNAVAILABLE = "此用戶端沒有被遮擋名條的設定，因此無法使用視線外淡化。"
L.LOS_COMBAT = "戰鬥中無法變更。請在戰鬥結束後再試。"
L.LOS_ON = "視線外淡化已開啟：從鏡頭看被牆壁或山丘擋住的怪物，其名條和進度條會變淡。"
L.LOS_OFF = "視線外淡化已關閉。"
L.LOS_FAILED = "無法變更此設定。"

L.SECTION_DISPLAY = "顯示"
L.SECTION_WARNINGS = "警告"
L.SECTION_LEARNING = "學習"
L.SECTION_TROUBLESHOOTING = "疑難排解"
L.OPT_ENABLED = "顯示進度條"
L.OPT_ENABLED_TIP = "在敵對名條上方顯示進度條，越接近其仇恨範圍，進度條越滿。"
L.OPT_FOCUS = "僅目標和滑鼠指向"
L.OPT_FOCUS_TIP = "只為你的目標和滑鼠指向的怪物顯示進度條。在擁擠區域更清爽；PullRadar 仍會測量並學習所有怪物。"
L.OPT_LEAD = "開始填充"
L.OPT_LEAD_TIP = "在仇恨範圍之外多少碼開始填充進度條。"
L.OPT_SIZE = "進度條大小"
L.OPT_SIZE_TIP = "進度條的縮放比例。"
L.OPT_HEIGHT = "進度條高度"
L.OPT_HEIGHT_TIP = "進度條與名條之間的距離（像素）。"
L.OPT_LOS = "淡化被遮擋的怪物"
L.OPT_LOS_TIP = "使用遊戲內建的設定，從鏡頭看被牆壁或山丘擋住的怪物，其名條（和進度條）會變淡。插件無法得知怪物實際能看到什麼，因此這只是近似。"
L.OPT_MINIMAP = "顯示小地圖按鈕"
L.OPT_MINIMAP_TIP = "在小地圖上顯示 PullRadar 按鈕。左鍵：設定；右鍵：顯示或隱藏進度條；拖曳可移動。"
L.OPT_SOUND = "警告音"
L.OPT_SOUND_TIP = "進度條填滿時（即即將拉怪時）播放聲音。最多每隔幾秒一次。"
L.OPT_FLASH = "畫面閃爍"
L.OPT_FLASH_TIP = "進度條填滿時畫面邊緣短暫閃紅。"
L.OPT_MESSAGES = "每次學習拉怪發訊息"
L.OPT_MESSAGES_TIP = "PullRadar 從一次拉怪中學習時，在聊天框寫一行簡短提示。"
L.OPT_BASE = "初始範圍"
L.OPT_BASE_TIP = "在學到足夠拉怪資料之前使用的同等級仇恨範圍。"
L.OPT_EXPORT = "匯出學習資料"
L.OPT_EXPORT_BUTTON = "匯出"
L.OPT_EXPORT_TIP = "將所有學習資料顯示為一行文字，方便複製和分享。"
L.OPT_IMPORT = "匯入拉怪資料"
L.OPT_IMPORT_BUTTON = "匯入"
L.OPT_IMPORT_TIP = "把別人匯出的拉怪資料加入你的資料中。"
L.OPT_FORGET = "忘記學習資料"
L.OPT_FORGET_BUTTON = "忘記"
L.OPT_FORGET_TIP = "刪除 PullRadar 學到的全部內容並重新開始。"
L.OPT_FORGET_CONFIRM = "確定要忘記 PullRadar 學到的全部內容嗎？"
L.OPT_RESET = "重設設定"
L.OPT_RESET_BUTTON = "重設"
L.OPT_RESET_TIP = "將所有設定恢復為預設值。學習資料會保留。"
L.OPT_DEBUG = "除錯視窗"
L.OPT_DEBUG_TIP = "顯示 PullRadar 對你的目標的測量和推斷，以及拉怪為何被學習或未被學習。方便回報問題。"
L.FORMAT_YARDS = "%d碼"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "點擊開啟設定。"

L.MINIMAP_LEFT = "左鍵：設定"
L.MINIMAP_RIGHT = "右鍵：顯示或隱藏進度條"
L.MINIMAP_DRAG = "拖曳：移動此按鈕"

L.DEBUG_TITLE = "除錯"
L.DEBUG_YOU = "你：戰鬥中 %s，潛行 %s，精確距離 %s"
L.DEBUG_MODEL = "模型：同等級 %s 碼，每級 %s 碼（拉怪 %d，未拉怪 %d，內建 %d）"
L.DEBUG_NO_TARGET = "目標：無（選取一個紅名怪物查看詳情）"
L.DEBUG_TARGET = "目標：等級 %+d%s"
L.DEBUG_STEP = "距離級距：%s-%s 碼"
L.DEBUG_DISTANCE = "距離：%s 碼（%s-%s），%s"
L.DEBUG_FINE = "精確"
L.DEBUG_STEPS = "5碼級距"
L.DEBUG_TIMED = "5碼級距 + 計時"
L.DEBUG_TRACKING = "候選點：%d，怪物速度：%s 碼/秒，重新開始：%d"
L.DEBUG_RADIUS = "仇恨範圍：%s 碼，進度條：%d%%"
L.DEBUG_RECENT = "最近："
L.DEBUG_IGNORED_COMBAT = "未學習此次拉怪：你已在戰鬥中"
L.DEBUG_IGNORED_STEALTH = "未學習此次拉怪：你處於潛行狀態"
L.DEBUG_IGNORED_ACTION = "未學習此次拉怪：你在 %.1f 秒前攻擊或施法"
L.DEBUG_IGNORED_UNMEASURED = "未學習此次拉怪：之前沒有測量到該怪物"
L.DEBUG_IGNORED_FAR = "未學習此次拉怪：怪物超出可測距離"
L.DEBUG_IGNORED_LEVEL = "未學習此次拉怪：等級 ??"
L.DEBUG_IGNORED_TARGET = "未學習此次拉怪：怪物攻擊了別人"
L.DEBUG_IGNORED_ACTED = "未學習此次拉怪：在確認怪物衝著你來之前你已攻擊或施法"
L.DEBUG_IGNORED_ODD = "未學習此次拉怪：不合理（距離不足 3 碼，或怪物在奔跑）"
L.DEBUG_IGNORED_SPAWN = "未學習此次拉怪：之前雙方沒有靠近（怪物可能剛剛重生或重置）"
L.DEBUG_IGNORED_OUTLIER = "未學習此次拉怪：%s 碼與預期相差太大（連帶仇恨？）"
L.DEBUG_LEARNED_PULL = "已學習拉怪：怪物 %+d，%s 碼"
L.DEBUG_LEARNED_NONPULL = "已學習未拉怪：怪物 %+d 在 %s 碼處保持平靜，範圍現為 %s 碼"
L.DEBUG_LOOT = "拾取中：%s，額外 %s 碼（拾取時拉怪 %d，滿 %d 次後啟用）"
L.DEBUG_LEARNED_LOOT = "已學習拾取時拉怪：怪物 %+d，%s 碼，額外距離現為 %s 碼"
