# YakRi 기술 스택 로고 모음

2026-09-30 기준 `/Users/daoule/Desktop/YakRi`의 의존성, 코드, 아키텍처 문서를 확인해 구성했다. 아래 로고는 발표 자료에서 기술을 설명하기 위한 원본 에셋이며 YakRi의 브랜드 로고가 아니다.

## 핵심 스택

| 영역 | 기술 | YakRi에서의 역할 | 로고 |
| --- | --- | --- | --- |
| 환자 앱 | Flutter | iOS·Android 앱 UI | ![Flutter](flutter.svg) |
| 환자 앱 | Dart | Flutter 앱 언어 | ![Dart](dart.svg) |
| 웹 | React | 환자 웹·약국 포털 UI | ![React](react.svg) |
| 웹 | TypeScript | 웹 코드 언어 | ![TypeScript](typescript.svg) |
| 웹 | Vite | 웹 개발·빌드 도구 | ![Vite](vite.svg) |
| 백엔드 | Supabase | 인증·API·Realtime·Edge Functions | ![Supabase](supabase.svg) |
| 데이터베이스 | PostgreSQL | 약품·약국·문의·응답 데이터 저장 | ![PostgreSQL](postgresql.svg) |

## 화면·지도 보조 기술

| 기술 | YakRi에서의 역할 | 로고 |
| --- | --- | --- |
| Three.js | 웹 소개 화면의 3D 장면 | ![Three.js](threejs.svg) |
| OpenStreetMap | 앱 지도에 쓰는 개발용 타일 | ![OpenStreetMap](openstreetmap.svg) |

## 개발·검증 도구

| 기술 | YakRi에서의 역할 | 로고 |
| --- | --- | --- |
| OrbStack | macOS에서 Docker 컨테이너를 실행해 로컬 Supabase를 띄우고 마이그레이션·pgTAP DB 테스트를 돌린다. 서비스 런타임에는 포함되지 않는다 | ![OrbStack](orbstack.png) |

PostGIS는 PostgreSQL의 공간 기능으로 거리 계산에 사용한다. `flutter_map`은 앱 지도 UI 라이브러리다. 두 기술은 이 모음에서 별도 로고 대신 이름으로 표기한다. Kakao Local 장소 검색은 09-30 원격 키 설정·함수 배포·실 API 확인 기록이 있다. Kakao Maps 네이티브 SDK도 연결했으며 10-01 iOS 번들 등록 기록이 있지만 실제 지도 표시 QA와 Android 등록은 남아 있다. Kakao 로고는 이 폴더에 아직 없으므로 로고 미수록을 미사용으로 해석하지 않는다. 현재 기술 상태는 [아키텍처](../../docs/ARCHITECTURE.md)를 따른다.

## 로고 원본과 사용 참고

| 파일 | 원본·브랜드 안내 |
| --- | --- |
| `flutter.svg` | [Flutter 공식 브랜드 페이지](https://flutter.dev/brand) |
| `dart.svg` | [Dart 공식 브랜드 자료](https://dart.dev/brand) |
| `react.svg` | [Vite 공식 React 템플릿의 React 에셋](https://github.com/vitejs/vite/blob/main/packages/create-vite/template-react/src/assets/react.svg) |
| `typescript.svg` | [TypeScript 공식 브랜드 자료](https://www.typescriptlang.org/branding/) |
| `vite.svg` | [Vite 공식 사이트](https://vite.dev/) |
| `supabase.svg` | [Supabase 공식 저장소의 로고 에셋](https://github.com/supabase/supabase/blob/master/packages/common/assets/images/supabase-logo-icon.svg) |
| `postgresql.svg` | [PostgreSQL 공식 위키 로고](https://wiki.postgresql.org/wiki/Logo) |
| `threejs.svg` | [Three.js 공식 저장소 아이콘](https://github.com/mrdoob/three.js/blob/master/files/icon.svg) |
| `orbstack.png` | OrbStack 공식 SVG 로고를 공개 출처에서 찾지 못해, 설치된 OrbStack 2.2.3 앱 아이콘(`AppIcon.icns`)을 1024px PNG로 변환했다. [OrbStack 공식 사이트](https://orbstack.dev/)도 PNG 아이콘만 제공한다 |
| `openstreetmap.svg` | [OpenStreetMap 공식 로고 목록](https://wiki.openstreetmap.org/wiki/Logos) |

발표 화면에는 로고를 원형·단색으로 재가공하지 않고 원본 비율을 유지한다. 기술 제공사가 YakRi를 후원하거나 인증한다는 표현은 사용하지 않는다. 지도 화면의 OpenStreetMap 출처 표시는 이 발표용 로고와 별개로 유지한다.
