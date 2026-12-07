-- 简体中文。缺少的条目会显示英文（Locales\enUS.lua）。

local _, ns = ...
if GetLocale() ~= "zhCN" then
  return
end
local L = ns.L

L.ON = "开启"
L.OFF = "关闭"
L.YES = "是"
L.NO = "否"
L.ACTIVE = "已启用"
L.NOT_AVAILABLE = "不可用"
L.FINE_INACTIVE = "此处不可用（5码步长）"

L.STATUS = "%s，可测距离 %d 档，精确距离：%s，视线外淡化：%s，学习消息：%s。"
L.NOTHING_LEARNED = "尚未学习。初始值：同等级时 %s 码。"
L.LEARNED_FROM = "已从 %d 次拉怪中学习：同等级时 %s 码，每差一级 %s 码。"
L.LEARNED_EXTRA = "另外使用了 %d 条未拉怪记录和 %d 条内置拉怪数据。"
L.LEARNED_PULL = "已学习一次拉怪：怪物 %+d 级，距离 %s 码。现在同等级时为 %s 码（基于 %d 次拉怪）。"
L.LOOT_STATUS = "拾取、开启或采集时：额外 %s 码（基于 %d 次拾取时拉怪，满 %d 次后启用）。"
L.LEARNED_LOOT = "已学习一次拾取时拉怪：怪物 %+d 级，距离 %s 码。拾取时进度条现在额外增加 %s 码（基于 %d 次拾取时拉怪）。"

L.HELP = {
  "/pr  - 打开设置",
  "/pr on | off  - 显示或隐藏进度条",
  "/pr minimap  - 显示或隐藏小地图按钮",
  "/pr focus  - 只为目标和鼠标指向的怪物显示进度条（开/关）",
  "/pr sound  - 进度条填满时播放警告音（开/关）",
  "/pr flash  - 进度条填满时屏幕闪烁（开/关）",
  "/pr lead <码>  - 在仇恨范围之外多少码开始填充进度条（默认 15）",
  "/pr size <数字>  - 进度条大小，例如 1.5（默认 1）",
  "/pr height <数字>  - 上下移动进度条（默认 6）",
  "/pr los  - 淡化墙壁或山丘后怪物的进度条（开/关）",
  "/pr messages  - 每学习一次拉怪就发一条聊天消息（开/关）",
  "/pr base <码>  - 学习较少时同等级的初始范围（默认 14）",
  "/pr export | import  - 分享学习数据（较长的导出请粘贴到导入窗口）",
  "/pr forget  - 忘记所有学习数据",
  "/pr reset  - 重置设置（保留学习数据）",
  "/pr status  - 显示 PullRadar 当前掌握的信息",
  "/pr debug  - 目标的调试窗口（开/关）",
}
L.BARS_ON = "进度条已开启。"
L.BARS_OFF = "进度条已关闭。"
L.MINIMAP_SHOWN = "已显示小地图按钮。"
L.MINIMAP_HIDDEN = "已隐藏小地图按钮。输入 /pr minimap 可恢复。"
L.TOGGLED_FOCUS = "仅目标和鼠标指向：%s"
L.TOGGLED_SOUND = "警告音：%s"
L.TOGGLED_FLASH = "警告闪烁：%s"
L.TOGGLED_DEBUG = "调试窗口：%s"
L.LEAD_SET = "进度条现在会在仇恨范围之外 %s 码开始填充。"
L.LEAD_INVALID = "请输入 5 到 40 之间的数字，例如 /pr lead 15"
L.SIZE_SET = "进度条大小：%s"
L.SIZE_INVALID = "请输入 0.5 到 3 之间的数字，例如 /pr size 1.5"
L.HEIGHT_SET = "进度条高度：%s"
L.HEIGHT_INVALID = "请输入 -50 到 100 之间的数字，例如 /pr height 10"
L.MESSAGES_SET = "学习消息：%s"
L.BASE_SET = "初始值：同等级时 %s 码。"
L.BASE_INVALID = "请输入 5 到 45 之间的数字，例如 /pr base 14"
L.FORGOT = "已忘记所有学习数据。"
L.RESET_DONE = "设置已重置。学习数据已保留。"
L.UPDATE_AVAILABLE = "PullRadar 有新版本（%s，你的是 %s）。请通过 CurseForge 更新。"

L.EXPORT_TITLE = "你的拉怪学习数据。按 Ctrl+C 复制。"
L.IMPORT_TITLE = "按 Ctrl+V 粘贴 PullRadar 导出数据，然后点击导入。"
L.IMPORT_BUTTON = "导入"
L.IMPORTED = "已导入 %d 条拉怪和 %d 条未拉怪记录。"
L.IMPORT_INVALID = "这不是 PullRadar 导出数据（应以 PR1: 开头）。"
L.IMPORT_NOTHING_NEW = "没有新内容：这些拉怪记录你都已经有了。"
L.IMPORT_TOO_LONG = "内容太长，聊天框可能会截断。请粘贴到这个窗口中。"

L.LOS_UNAVAILABLE = "此客户端没有被遮挡姓名板的设置，因此无法使用视线外淡化。"
L.LOS_COMBAT = "战斗中无法更改。请在战斗结束后再试。"
L.LOS_ON = "视线外淡化已开启：从镜头看被墙壁或山丘挡住的怪物，其姓名板和进度条会变淡。"
L.LOS_OFF = "视线外淡化已关闭。"
L.LOS_FAILED = "无法更改该设置。"

L.SECTION_DISPLAY = "显示"
L.SECTION_WARNINGS = "警告"
L.SECTION_LEARNING = "学习"
L.SECTION_TROUBLESHOOTING = "故障排查"
L.OPT_ENABLED = "显示进度条"
L.OPT_ENABLED_TIP = "在敌对姓名板上方显示进度条，越接近其仇恨范围，进度条越满。"
L.OPT_FOCUS = "仅目标和鼠标指向"
L.OPT_FOCUS_TIP = "只为你的目标和鼠标指向的怪物显示进度条。在拥挤区域更清爽；PullRadar 仍会测量并学习所有怪物。"
L.OPT_LEAD = "开始填充"
L.OPT_LEAD_TIP = "在仇恨范围之外多少码开始填充进度条。"
L.OPT_SIZE = "进度条大小"
L.OPT_SIZE_TIP = "进度条的缩放比例。"
L.OPT_HEIGHT = "进度条高度"
L.OPT_HEIGHT_TIP = "进度条与姓名板之间的距离（像素）。"
L.OPT_LOS = "淡化被遮挡的怪物"
L.OPT_LOS_TIP = "使用游戏自带的设置，从镜头看被墙壁或山丘挡住的怪物，其姓名板（和进度条）会变淡。插件无法知道怪物实际能看到什么，因此这只是近似。"
L.OPT_MINIMAP = "显示小地图按钮"
L.OPT_MINIMAP_TIP = "在小地图上显示 PullRadar 按钮。左键：设置；右键：显示或隐藏进度条；拖动可移动。"
L.OPT_SOUND = "警告音"
L.OPT_SOUND_TIP = "进度条填满时（即即将拉怪时）播放声音。最多每隔几秒一次。"
L.OPT_FLASH = "屏幕闪烁"
L.OPT_FLASH_TIP = "进度条填满时屏幕边缘短暂闪红。"
L.OPT_MESSAGES = "每次学习拉怪发消息"
L.OPT_MESSAGES_TIP = "PullRadar 从一次拉怪中学习时，在聊天框写一行简短提示。"
L.OPT_BASE = "初始范围"
L.OPT_BASE_TIP = "在学到足够拉怪数据之前使用的同等级仇恨范围。"
L.OPT_EXPORT = "导出学习数据"
L.OPT_EXPORT_BUTTON = "导出"
L.OPT_EXPORT_TIP = "将所有学习数据显示为一行文字，便于复制和分享。"
L.OPT_IMPORT = "导入拉怪数据"
L.OPT_IMPORT_BUTTON = "导入"
L.OPT_IMPORT_TIP = "把别人导出的拉怪数据添加到你的数据中。"
L.OPT_FORGET = "忘记学习数据"
L.OPT_FORGET_BUTTON = "忘记"
L.OPT_FORGET_TIP = "删除 PullRadar 学到的全部内容并重新开始。"
L.OPT_FORGET_CONFIRM = "确定要忘记 PullRadar 学到的全部内容吗？"
L.OPT_RESET = "重置设置"
L.OPT_RESET_BUTTON = "重置"
L.OPT_RESET_TIP = "将所有设置恢复为默认值。学习数据会保留。"
L.OPT_DEBUG = "调试窗口"
L.OPT_DEBUG_TIP = "显示 PullRadar 对你的目标的测量和推断，以及拉怪为何被学习或未被学习。便于报告问题。"
L.FORMAT_YARDS = "%d码"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "点击打开设置。"

L.MINIMAP_LEFT = "左键：设置"
L.MINIMAP_RIGHT = "右键：显示或隐藏进度条"
L.MINIMAP_DRAG = "拖动：移动此按钮"

L.DEBUG_TITLE = "调试"
L.DEBUG_YOU = "你：战斗中 %s，潜行 %s，精确距离 %s"
L.DEBUG_MODEL = "模型：同等级 %s 码，每级 %s 码（拉怪 %d，未拉怪 %d，内置 %d）"
L.DEBUG_NO_TARGET = "目标：无（选中一个红名怪物查看详情）"
L.DEBUG_TARGET = "目标：等级 %+d%s"
L.DEBUG_STEP = "距离档位：%s-%s 码"
L.DEBUG_DISTANCE = "距离：%s 码（%s-%s），%s"
L.DEBUG_FINE = "精确"
L.DEBUG_STEPS = "5码步长"
L.DEBUG_TIMED = "5码步长 + 计时"
L.DEBUG_TRACKING = "候选点：%d，怪物速度：%s 码/秒，重新开始：%d"
L.DEBUG_RADIUS = "仇恨范围：%s 码，进度条：%d%%"
L.DEBUG_RECENT = "最近："
L.DEBUG_IGNORED_COMBAT = "未学习此次拉怪：你已在战斗中"
L.DEBUG_IGNORED_STEALTH = "未学习此次拉怪：你处于潜行状态"
L.DEBUG_IGNORED_ACTION = "未学习此次拉怪：你在 %.1f 秒前攻击或施法"
L.DEBUG_IGNORED_UNMEASURED = "未学习此次拉怪：此前没有测量到该怪物"
L.DEBUG_IGNORED_FAR = "未学习此次拉怪：怪物超出可测距离"
L.DEBUG_IGNORED_LEVEL = "未学习此次拉怪：等级 ??"
L.DEBUG_IGNORED_TARGET = "未学习此次拉怪：怪物攻击了别人"
L.DEBUG_IGNORED_ACTED = "未学习此次拉怪：在确认怪物冲你而来之前你已攻击或施法"
L.DEBUG_IGNORED_ODD = "未学习此次拉怪：不合理（距离不足 3 码，或怪物在奔跑）"
L.DEBUG_IGNORED_SPAWN = "未学习此次拉怪：之前双方没有靠近（怪物可能刚刚刷新或重置）"
L.DEBUG_IGNORED_OUTLIER = "未学习此次拉怪：%s 码与预期相差太大（连带仇恨？）"
L.DEBUG_LEARNED_PULL = "已学习拉怪：怪物 %+d，%s 码"
L.DEBUG_LEARNED_NONPULL = "已学习未拉怪：怪物 %+d 在 %s 码处保持平静，范围现为 %s 码"
L.DEBUG_LOOT = "拾取中：%s，额外 %s 码（拾取时拉怪 %d，满 %d 次后启用）"
L.DEBUG_LEARNED_LOOT = "已学习拾取时拉怪：怪物 %+d，%s 码，额外距离现为 %s 码"
