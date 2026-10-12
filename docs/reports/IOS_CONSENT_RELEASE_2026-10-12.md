# 첫 실행 동의/서명 포함 iPhone 릴리즈 — 2026-10-12

## 준비와 검증

- 최신 앱의 최초 문서 동의·자필 서명/접근성 대안, Pretendard 기본 UI 및 고운바탕 로그인 브랜드 포함.
- 비공개 기존 빌드 설정 `.env.auth.json` 사용, release1.0.0(1), bundle ID `kr.ac.daelim.yakri.yakriPatient`.
- 빌드31.0초·86.1MB. codesign deep/strict 통과. 샌드박스 내부에서는 신뢰 조회가 제한되어 실패했으나 권한 있는 동일 검증에서 성공했다.
- 설치 대상 아이폰이 프로파일에 포함됨, Pretendard TTF6종 번들 확인. 프로파일 만료2026-10-16 18:24:23 KST.
- 같은 구현의 Flutter271 및 신규 동의/저장/재시도·작은 화면 검사는 [구현 보고서](WEB_LANGUAGE_MOTION_CONSENT_2026-10-12.md). 릴리즈 시 최신 소스 정적 분석도 통과했다.

## 무선 연결 복구

사용자는 무선 설치를 요청했다. 같은 Wi‑Fi·잠금 해제에도 GreenVision이 unavailable이고 설치가 CoreDeviceError4016으로 즉시 거절됐다. Mac CoreDeviceService를 1회 재시작해도 동일했다. 사용자 아이폰 핫스팟으로 Mac 연결을 변경한 뒤 available(paired)로 복구됐다. 기존 공유기 환경에서 연결이 실패한 정확한 네트워크 원인은 확정하지 않았다.

## 설치/실행 상태

핫스팟 연결 후 선제 제거 없는 직접 무선 업데이트와 앱 실행을 완료했다. 설치 JSON outcome success, sequence4248. 실행 JSON outcome success, PID46152. 실제 계정/서명 제스처 왕복 검증과 별개인 설치·프로세스 실행 확인이다.

- 빌드 로그: `/private/tmp/yakri-consent-release-build-20261012.log`
- 분석 로그: `/private/tmp/yakri-consent-release-analyze-20261012.log`
- 설치 결과: `/private/tmp/yakri-consent-install-hotspot-20261012.json`
- 실행 결과: `/private/tmp/yakri-consent-launch-20261012.json`

서명 그림은 원본 저장/서버 전송 없이 화면 확인에만 사용한다. 실제 사용자의 약관 동의와 서명은 사용자가 직접 수행한다. 실제 계정 문의 왕복·Android QA는 별도다.
