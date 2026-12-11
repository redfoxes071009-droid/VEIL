# VEIL (베일)

변이와 오염으로 붕괴한 세계에서 J가 큐브의 진실을 추적하는 2D SF 디스토피아 싱글플레이 RPG.

- 엔진: **Godot 4.7.2** (표준판, GDScript) · 렌더러: GL Compatibility
- 현재 버전: **1.0.0 — 장막 A 전체** (웹에서 바로 플레이: https://redfoxes071009-droid.github.io/VEIL/)
- 기획: 「VEIL 최초 기획 분석 보고서」(Claude Docs) · UI 설계: Figma 「VEIL — 프로토타입 UI」

## 실행 방법

1. [Godot 4.7.2](https://godotengine.org/download)를 설치합니다 (.NET 아닌 표준판).
2. Godot 프로젝트 관리자에서 **가져오기** → 이 폴더의 `project.godot` 선택.
3. 처음 열면 리소스 가져오기가 끝날 때까지 기다린 뒤 **F5**(실행).

현재 할 수 있는 것:

- **스토리** — 장막 A 파트 P1 · 01 · 02, 노드 34개(전투 26 · 기록 8 · 보스 4). 가로로 이어지는 지도(휠 · 끌기 · 방향키 · 장막 화살표), 기록 열람 → 다음 스테이지 해금
- **전투** — 4인 실시간 전투, 지휘 캐릭터 직접 조작(나머지 AI), 지휘 교대, 별 3개 평가(클리어 · 아무도 쓰러지지 않음 · 제한 시간), 소탕(별 3개), 자동 전투(T) · 2배속(X), 보스 광역기 예고
- **파티 편성** — 출격 전 지휘 캐릭터 선택, 파티 전투력 · 권장 레벨
- **육성** — 레벨업 · 돌파 · 스킬 · 무기 · 프로파일 (캐릭터별 정보 화면)
- **모집** — 픽업 모집 1회 · 10회, 보장, 결과 창
- **건설** — 발전소(에너지) · 제작소(크레딧) · 연구실(크리스탈) · 정보실(조각), 캐릭터 배치 보너스, 12시간 누적, 업그레이드
- **임무** — 일일(활동 포인트 상자) · 주간 · 업적, 출석 체크 7일 주기
- **그 밖** — 상점 · 배틀패스 · 파견임무 · 우편 · 공지 · 이벤트 · 창고 · 설정 · 처음 안내 · 효과음/배경음. 진행은 자동 저장

## 테스트

```bash
godot --headless --import                 # 최초 1회
godot --headless res://tests/run_tests.tscn  # 실패가 있으면 종료 코드 1
```

## 폴더

| 폴더 | 내용 |
| --- | --- |
| `scripts/core/` | 오토로드: EventBus, InputConfig, SettingsManager, GameManager, SceneManager |
| `scripts/ui/` | 타이틀, 일시정지, 설정 패널, 공통 스타일(UiStyle) |
| `scenes/` | main(부팅), ui, maps, gameplay |
| `data/localization/` | 번역 CSV (모든 화면 문구는 번역 키로 작성) |
| `assets/placeholder/` | 임시 리소스 전용 (최종 빌드 전 0개가 목표) |
| `tests/` | 단위·통합 테스트, 화면 캡처 도구 |

## 조작 (PC 기본)

이동 WASD · 조준 마우스 · 대상 지정 좌클릭 · Q 스킬(J: 짧게 관통 / 길게 은신) · R 궁극기 · Space 회피 · F 단말 조사 · T 자동 전투 · X 2배속 · Esc 일시정지
동료 스킬 1 라 · 2 스테이지 · 3 페이즈 / 궁극기 Shift+1·2·3. 궁극기는 오염도 100% + 쿨타임. 설정에서 동료 스킬 자동 사용 가능.

## 라이선스 메모

- 캐릭터 일러스트·초상: 사용자 제공 캐릭터 기획 PDF에서 잘라 사용 (`assets/characters/`).

- Noto Sans KR, Rajdhani, Roboto Condensed: SIL Open Font License 1.1 (`assets/fonts/OFL-*.txt`). 게임에 포함해 배포 가능.
- 효과음 · 배경음: 게임용으로 직접 합성한 원본 (`assets/audio/`).
- 전투 바닥 · 캐릭터 토큰: 직접 생성 (`assets/battle/`, `assets/characters/*/token.png`).
