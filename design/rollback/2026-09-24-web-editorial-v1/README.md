# 2026-09-24 소개 페이지 리팩터링 전 버전

이 폴더는 Cloudflare Pages에 배포됐던 2026-09-23 편집형 히어로 버전의 `IntroPage.tsx`, `App.tsx`, `global.css`, `sw.js`, 배포 ZIP을 보존합니다.

코드 복원 시 각 파일을 원래 경로에 복사하고 새 `src/styles/intro.css` import를 제거합니다. 운영 화면을 즉시 되돌릴 때는 Cloudflare Pages의 직전 프로덕션 배포를 롤백하거나 보관한 ZIP을 다시 업로드할 수 있습니다.
