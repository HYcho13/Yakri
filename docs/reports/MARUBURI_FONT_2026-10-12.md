# 마루 부리 기본 글꼴 교체 — 2026-10-12

## 변경과 범위

- 사용자 지정 https://noonnu.cc/font_page/487 의 마루 부리를 앱/웹 기본 UI에 적용했다.
- 앱 ThemeData·별도 AppBar 제목·Splash의 기존 Pretendard 지정은 YakriTypography.primaryFamily로 통일했다. 로그인 브랜드 이름은 기존 GowunBatang 유지, 아이콘 폰트는 별도 유지한다.
- 앱은 공식 OTF5종을 pubspec에 번들, 웹은 자체 호스팅 WOFF2 5종·font-display swap·Regular preload를 사용한다. textarea를 포함한 폼 컨트롤은 기본 폰트를 상속한다.
- 제공 굵기는200/300/400/600/700. 기존800/900 텍스트는 제공되는 가장 굵은700에 대응한다. 파일을 합성/변조하지 않았다.
- design/tokens의 typography와 Flutter 상수를 대응시켰다. 기존 Pretendard 원본은 복구용으로 남기되 앱 기본 번들 등록에서 제외했다.
- 공식 OTF 합계3,372,440바이트, TTF 합계16,218,684바이트. 작은 원본 형식을 선택했으며 변환·서브셋 생성은 하지 않았다.

## 원본과 라이선스

- 제작자 배포: https://hangeul.naver.com/font
- 공식 원본 ZIP: https://hangeul.naver.com/hangeul_static/webfont/zips/maruburi.zip (내부 MaruBuriOTF.zip).
- 공식 웹 원본: https://hangeul.pstatic.net/hangeul_static/webfont/MaruBuri/MaruBuri-Regular.woff2 및 각 굵기.
- 공식 안내: https://help.naver.com/service/11029/contents/18088?lang=ko&osType=PC
- 저작권/라이선스 전문은 앱 assets/fonts와 웹 public/fonts의 MaruBuri-LICENSE.txt에 포함했다. LEGAL_COMPLIANCE.md는 수정하지 않았다.

| 파일 | 연결 굵기 | 앱 OTF SHA256 | 웹 WOFF2 SHA256 |
| --- | --- | --- | --- |
| ExtraLight | 200 | 0421090c48dd80bb027335f56980d78e4be9af70f8c2a00250e1a3a3ecaf18f0 | b3682d69595423f674eb1080e4e94f12593529feffbe7d10581fe073a51e1879 |
| Light | 300 | fe93efe7872481371f21905441a41166d7ac4ac57d2d05c18ee041b4ebe0045f | fd44a6c5aba3833158b85a08b9e47c7fc9f45c61b77e87c4839add8b9c4fafaa |
| Regular | 400 | 79451e27328ba230b6b39ab41ac039390fce3de41be2a3f745d5eb8b24f35b90 | 4cf1341cf2f23fb3e263712dfde1d8f25eedcc328b696a2e5a2c8add55e5c17b |
| SemiBold | 600 | 18dfd1167d44877a5afc1386db5f09c3ea494ab83a5adf0a64953c43c208dd21 | 7aef4862fa3219b0a7deb6746e27116a38c4069f4424eb51edf103b29795f5c2 |
| Bold | 700 | 8226dcc1e975ba48d8b34cc97417e26712a5a5c3d25a8b18844d72c046d6f85b | 2fddd698f58d6e105ae5b4273a72036ec646c7e5ff0b257288ee8ba62650bfac |

## 검증·배포

- Flutter264개·분석 오류0·포맷215파일 변경0 통과. 작은 화면/큰 글자/키보드·브랜드 locale·가입 회귀 포함.
- 웹166개·TypeScript·Vite build·수정 웹 파일 포맷·diff 검사 통과. 별도 lint 명령은 없다.
- Simulator iPhone18Pro(D2), iOS27 debug 빌드21.4초·설치·실행PID25408. 실제 로그인 제목/본문/입력/버튼은 마루 부리, 브랜드 이름은 고운바탕으로 표시됨을 확인했다. [앱 미리보기](../../design/qa/auth-maruburi-20261012.png).
- 웹 https://74bdd7a9.yakri-demo.pages.dev 및 운영 yakri-demo.pages.dev 배포. SW45와 운영 Regular WOFF2 원본 SHA 일치 확인. Chrome에서 메뉴/로그인 제목/본문/버튼의 실제 글꼴 표시 확인.
- iOS release32.9초·81.8MB·코드 서명 검증 통과. GreenVision 직접 업데이트4240·실행PID45627, 설치/실행 JSON outcome success. 기존 앱 선제 제거 없음.
- 설치 `/private/tmp/yakri-maruburi-install-20261012.json`, 실행 `/private/tmp/yakri-maruburi-launch-20261012.json`.

## 확인 범위

실제 시뮬레이터·Chrome 글꼴과 아이폰 설치/프로세스 실행을 확인했다. 네이티브 실제 계정 문의 왕복, 모든 화면의 iOS/Android/Safari 외관 확인과 효과 측정은 별도 TODO다. 코드·서버 인증/권한·의료 기능은 변경하지 않았다.
