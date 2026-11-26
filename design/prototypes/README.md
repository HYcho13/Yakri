# 디자인 프로토타입 (HTML)

브라우저로 바로 여는 단일 HTML 파일이에요. 모든 데이터는 예시이고 서버와 연결되지 않아요.

| 파일 | 내용 |
|---|---|
| `patient-app-mockup.html` | 환자 앱 목업(iOS 스타일). 앱 색상·흐름의 기준 |
| `pharmacy-terminal-mockup.html` | 약국 단말기 목업. 항상 기기 틀로 보이고, 위쪽 막대에서 세로·가로와 기기 크기(iPad 프리셋 또는 폭×높이 직접 입력)를 바꿔요. 창보다 크면 비율대로 줄어 잘리지 않아요 |
| `pharmacy-terminal-workflow.html` | 단말기 와이어프레임·사용자 흐름·예외·개발 인계 문서 |

- 색 기준: `design/tokens/tokens.json`의 `patientApp`과 Flutter `YakriPalette`가 목업 값과 같아요.
- 파일을 고치면 같은 이름으로 덮어쓰고 `docs/AI_HANDOFF.md`에 남겨 주세요.
