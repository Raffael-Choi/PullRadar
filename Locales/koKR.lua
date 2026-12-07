-- 한국어. 빠진 항목은 영어로 표시됩니다 (Locales\enUS.lua).

local _, ns = ...
if GetLocale() ~= "koKR" then
  return
end
local L = ns.L

L.ON = "켜짐"
L.OFF = "꺼짐"
L.YES = "예"
L.NO = "아니요"
L.ACTIVE = "활성"
L.NOT_AVAILABLE = "사용 불가"
L.FINE_INACTIVE = "여기서는 사용 불가 (5미터 단위)"

L.STATUS = "%s, 측정 가능한 거리 %d단계, 정밀 거리: %s, 시야 밖 흐리게: %s, 학습 메시지: %s."
L.NOTHING_LEARNED = "아직 학습한 내용이 없습니다. 시작값: 같은 레벨에서 %s미터."
L.LEARNED_FROM = "%d번의 풀링에서 학습: 같은 레벨에서 %s미터, 레벨 차이당 %s미터."
L.LEARNED_EXTRA = "추가로 비풀링 기록 %d개와 내장 풀링 %d개를 사용합니다."
L.LEARNED_PULL = "풀링 학습: 몬스터 %+d레벨, 거리 %s미터. 이제 같은 레벨에서 %s미터 (풀링 %d번 기준)."
L.LOOT_STATUS = "전리품 획득, 열기, 채집 중: %s미터 추가 (전리품 획득 중 풀링 %d번 기준, %d번부터 사용)."
L.LEARNED_LOOT = "전리품 획득 중 풀링 학습: 몬스터 %+d레벨, 거리 %s미터. 이제 전리품 획득 중에는 바에 %s미터를 더합니다 (풀링 %d번 기준)."

L.HELP = {
  "/pr  - 설정 열기",
  "/pr on | off  - 바 표시 또는 숨기기",
  "/pr minimap  - 미니맵 버튼 표시 또는 숨기기",
  "/pr focus  - 대상과 마우스 아래 몬스터만 바 표시 (켜기/끄기)",
  "/pr sound  - 바가 가득 차면 경고음 (켜기/끄기)",
  "/pr flash  - 바가 가득 차면 화면 번쩍임 (켜기/끄기)",
  "/pr lead <미터>  - 범위보다 이만큼 앞에서 바가 차기 시작 (기본값 15)",
  "/pr size <숫자>  - 바 크기, 예: 1.5 (기본값 1)",
  "/pr height <숫자>  - 바를 위아래로 이동 (기본값 6)",
  "/pr los  - 벽이나 언덕 뒤에 숨은 몬스터의 바를 흐리게 (켜기/끄기)",
  "/pr messages  - 풀링을 학습할 때마다 채팅 메시지 (켜기/끄기)",
  "/pr base <미터>  - 학습이 적을 때 같은 레벨의 시작 범위 (기본값 14)",
  "/pr export | import  - 학습한 내용 공유 (긴 내보내기는 가져오기 창에 붙여넣기)",
  "/pr forget  - 학습한 내용 모두 잊기",
  "/pr reset  - 설정 초기화 (학습한 내용은 유지)",
  "/pr status  - PullRadar가 지금 알고 있는 내용 보기",
  "/pr debug  - 대상에 대한 디버그 창 (켜기/끄기)",
}
L.BARS_ON = "바 켜짐."
L.BARS_OFF = "바 꺼짐."
L.MINIMAP_SHOWN = "미니맵 버튼이 표시됩니다."
L.MINIMAP_HIDDEN = "미니맵 버튼을 숨겼습니다. /pr minimap 으로 다시 표시합니다."
L.TOGGLED_FOCUS = "대상과 마우스만: %s"
L.TOGGLED_SOUND = "경고음: %s"
L.TOGGLED_FLASH = "경고 번쩍임: %s"
L.TOGGLED_DEBUG = "디버그 창: %s"
L.LEAD_SET = "이제 범위보다 %s미터 앞에서 바가 차기 시작합니다."
L.LEAD_INVALID = "5에서 40 사이의 숫자를 입력하세요. 예: /pr lead 15"
L.SIZE_SET = "바 크기: %s"
L.SIZE_INVALID = "0.5에서 3 사이의 숫자를 입력하세요. 예: /pr size 1.5"
L.HEIGHT_SET = "바 높이: %s"
L.HEIGHT_INVALID = "-50에서 100 사이의 숫자를 입력하세요. 예: /pr height 10"
L.MESSAGES_SET = "학습 메시지: %s"
L.BASE_SET = "시작값: 같은 레벨에서 %s미터."
L.BASE_INVALID = "5에서 45 사이의 숫자를 입력하세요. 예: /pr base 14"
L.FORGOT = "학습한 내용을 모두 잊었습니다."
L.RESET_DONE = "설정을 초기화했습니다. 학습한 내용은 유지됩니다."
L.UPDATE_AVAILABLE = "새 버전의 PullRadar가 있습니다 (%s, 현재 %s). CurseForge에서 업데이트하세요."

L.EXPORT_TITLE = "학습한 풀링 기록입니다. Ctrl+C로 복사하세요."
L.IMPORT_TITLE = "PullRadar 내보내기를 Ctrl+V로 붙여넣고 가져오기를 누르세요."
L.IMPORT_BUTTON = "가져오기"
L.IMPORTED = "풀링 %d개와 비풀링 %d개를 가져왔습니다."
L.IMPORT_INVALID = "PullRadar 내보내기가 아닙니다 (PR1:로 시작해야 합니다)."
L.IMPORT_NOTHING_NEW = "새로운 내용이 없습니다. 이 풀링 기록은 모두 이미 있습니다."
L.IMPORT_TOO_LONG = "채팅창에 넣기에는 너무 길어 잘렸을 수 있습니다. 이 창에 붙여넣으세요."

L.LOS_UNAVAILABLE = "이 클라이언트에는 가려진 이름표 설정이 없어 시야 밖 흐리게 기능을 사용할 수 없습니다."
L.LOS_COMBAT = "전투 중에는 바꿀 수 없습니다. 전투가 끝난 뒤 다시 시도하세요."
L.LOS_ON = "시야 밖 흐리게 켜짐: 카메라에서 볼 때 벽이나 언덕 뒤에 숨은 몬스터는 이름표와 바가 흐려집니다."
L.LOS_OFF = "시야 밖 흐리게 꺼짐."
L.LOS_FAILED = "설정을 바꿀 수 없었습니다."

L.SECTION_DISPLAY = "표시"
L.SECTION_WARNINGS = "경고"
L.SECTION_LEARNING = "학습"
L.SECTION_TROUBLESHOOTING = "문제 해결"
L.OPT_ENABLED = "바 표시"
L.OPT_ENABLED_TIP = "적 이름표 위에 바를 표시합니다. 어그로 범위에 가까워질수록 바가 찹니다."
L.OPT_FOCUS = "대상과 마우스만"
L.OPT_FOCUS_TIP = "대상과 마우스 아래 몬스터에만 바를 표시합니다. 붐비는 곳에서 덜 어수선하며, PullRadar는 모든 몬스터를 계속 측정하고 학습합니다."
L.OPT_LEAD = "채우기 시작"
L.OPT_LEAD_TIP = "어그로 범위보다 몇 미터 앞에서 바가 차기 시작할지 정합니다."
L.OPT_SIZE = "바 크기"
L.OPT_SIZE_TIP = "바의 크기 비율입니다."
L.OPT_HEIGHT = "바 높이"
L.OPT_HEIGHT_TIP = "이름표 위로 떨어진 바의 거리(픽셀)입니다."
L.OPT_LOS = "가려진 몬스터 흐리게"
L.OPT_LOS_TIP = "카메라에서 볼 때 벽이나 언덕 뒤에 숨은 몬스터의 이름표(와 바)를 흐리게 하는 WoW 자체 설정을 사용합니다. 애드온은 몬스터가 실제로 무엇을 보는지 알 수 없으므로 근사치입니다."
L.OPT_MINIMAP = "미니맵 버튼 표시"
L.OPT_MINIMAP_TIP = "미니맵에 PullRadar 버튼을 표시합니다. 왼쪽 클릭: 설정, 오른쪽 클릭: 바 표시/숨기기, 끌어서 이동."
L.OPT_SOUND = "경고음"
L.OPT_SOUND_TIP = "바가 가득 차면, 즉 풀링 직전에 소리를 냅니다. 몇 초에 한 번까지만 울립니다."
L.OPT_FLASH = "화면 번쩍임"
L.OPT_FLASH_TIP = "바가 가득 차면 화면 가장자리가 잠깐 붉게 번쩍입니다."
L.OPT_MESSAGES = "풀링 학습 메시지"
L.OPT_MESSAGES_TIP = "PullRadar가 풀링에서 학습할 때마다 채팅에 짧게 알려줍니다."
L.OPT_BASE = "시작 범위"
L.OPT_BASE_TIP = "충분한 풀링을 학습하기 전까지 사용하는 같은 레벨의 어그로 범위입니다."
L.OPT_EXPORT = "학습한 풀링 내보내기"
L.OPT_EXPORT_BUTTON = "내보내기"
L.OPT_EXPORT_TIP = "학습한 내용 전체를 복사해서 공유할 수 있는 한 줄 텍스트로 보여줍니다."
L.OPT_IMPORT = "풀링 가져오기"
L.OPT_IMPORT_BUTTON = "가져오기"
L.OPT_IMPORT_TIP = "다른 사람이 내보낸 풀링 기록을 내 기록에 더합니다."
L.OPT_FORGET = "학습한 풀링 잊기"
L.OPT_FORGET_BUTTON = "잊기"
L.OPT_FORGET_TIP = "PullRadar가 학습한 내용을 모두 지우고 처음부터 다시 시작합니다."
L.OPT_FORGET_CONFIRM = "PullRadar가 학습한 내용을 모두 잊을까요?"
L.OPT_RESET = "설정 초기화"
L.OPT_RESET_BUTTON = "초기화"
L.OPT_RESET_TIP = "모든 설정을 기본값으로 되돌립니다. 학습한 내용은 유지됩니다."
L.OPT_DEBUG = "디버그 창"
L.OPT_DEBUG_TIP = "PullRadar가 대상에 대해 측정하고 추정하는 내용과 풀링을 학습했거나 하지 않은 이유를 보여줍니다. 버그 제보에 유용합니다."
L.FORMAT_YARDS = "%d미터"
L.FORMAT_SCALE = "%.1fx"

L.COMPARTMENT_CLICK = "클릭하면 설정이 열립니다."

L.MINIMAP_LEFT = "왼쪽 클릭: 설정"
L.MINIMAP_RIGHT = "오른쪽 클릭: 바 표시/숨기기"
L.MINIMAP_DRAG = "끌기: 버튼 이동"

L.DEBUG_TITLE = "디버그"
L.DEBUG_YOU = "나: 전투 중 %s, 은신 %s, 정밀 거리 %s"
L.DEBUG_MODEL = "모델: 같은 레벨에서 %s미터, 레벨당 %s미터 (풀링 %d, 비풀링 %d, 내장 %d)"
L.DEBUG_NO_TARGET = "대상: 없음 (붉은 몬스터를 대상으로 잡으면 자세히 보입니다)"
L.DEBUG_TARGET = "대상: 레벨 %+d%s"
L.DEBUG_STEP = "거리 단계: %s-%s미터"
L.DEBUG_DISTANCE = "거리: %s미터 (%s-%s), %s"
L.DEBUG_FINE = "정밀"
L.DEBUG_STEPS = "5미터 단위"
L.DEBUG_TIMED = "5미터 단위 + 타이밍"
L.DEBUG_TRACKING = "후보: %d, 몬스터 속도: %s미터/초, 재시작: %d"
L.DEBUG_RADIUS = "어그로 범위: %s미터, 바: %d%%"
L.DEBUG_RECENT = "최근:"
L.DEBUG_IGNORED_COMBAT = "풀링 학습 안 함: 이미 전투 중이었습니다"
L.DEBUG_IGNORED_STEALTH = "풀링 학습 안 함: 은신 중이었습니다"
L.DEBUG_IGNORED_ACTION = "풀링 학습 안 함: %.1f초 전에 공격하거나 주문을 시전했습니다"
L.DEBUG_IGNORED_UNMEASURED = "풀링 학습 안 함: 직전에 몬스터를 측정하지 못했습니다"
L.DEBUG_IGNORED_FAR = "풀링 학습 안 함: 몬스터가 측정 가능한 거리 밖이었습니다"
L.DEBUG_IGNORED_LEVEL = "풀링 학습 안 함: 레벨 ??"
L.DEBUG_IGNORED_TARGET = "풀링 학습 안 함: 몬스터가 다른 사람을 공격했습니다"
L.DEBUG_IGNORED_ACTED = "풀링 학습 안 함: 몬스터가 당신을 노리는지 확인되기 전에 공격하거나 주문을 시전했습니다"
L.DEBUG_IGNORED_ODD = "풀링 학습 안 함: 비정상 (3미터 이내였거나 몬스터가 달리고 있었음)"
L.DEBUG_IGNORED_SPAWN = "풀링 학습 안 함: 직전에 서로 가까워지지 않았습니다 (몬스터가 방금 생성되었거나 초기화되었을 수 있음)"
L.DEBUG_IGNORED_OUTLIER = "풀링 학습 안 함: %s미터는 예상과 너무 다릅니다 (무리 어그로?)"
L.DEBUG_LEARNED_PULL = "풀링 학습: 몬스터 %+d, %s미터"
L.DEBUG_LEARNED_NONPULL = "비풀링 학습: 몬스터 %+d이(가) %s미터에서 가만히 있음, 이제 범위 %s미터"
L.DEBUG_LOOT = "전리품 획득: %s, 추가 %s미터 (전리품 획득 중 풀링 %d, %d번부터 사용)"
L.DEBUG_LEARNED_LOOT = "전리품 획득 중 풀링 학습: 몬스터 %+d, %s미터, 추가 거리 이제 %s미터"
