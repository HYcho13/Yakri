# 웹 스타일 변경 전 복원본

2026-09-22 YakRi 웹의 Obscura 참고 스타일·모션 작업 **직전 파일 전체**를 보관한다. 복원하려면 저장소 루트에서 다음 명령을 실행한다.

```sh
cp design/rollback/2026-09-22-web-before-motion/global.css apps/pharmacy_portal/src/styles/global.css
cp design/rollback/2026-09-22-web-before-motion/PatientWebPage.tsx apps/pharmacy_portal/src/pages/PatientWebPage.tsx
cp design/rollback/2026-09-22-web-before-motion/IntroPage.tsx apps/pharmacy_portal/src/pages/IntroPage.tsx
cp design/rollback/2026-09-22-web-before-motion/App.tsx apps/pharmacy_portal/src/App.tsx
```

복원본은 변경 전 미커밋 작업까지 포함한 파일 내용이다. 이후의 정상 변경도 덮어쓰므로 필요한 변경을 먼저 비교한다.
