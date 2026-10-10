# 웹 검색 디자인 레퍼런스 분석 (2026-09-27)

## 입력과 분석 범위

사용자 제공 `/Users/daoule/Downloads/bleibtgleich.dev.har`의 전체 39개 entry를 순회하고, 본문 36개를 인코딩에 따라 해독했다. 1 HTML·2 CSS·18 JavaScript 본문과 이미지·폰트 응답을 분류했다. 요청 헤더·쿠키는 저장소에 복사하지 않았다. 원본 본문은 임시 `/private/tmp/yakri-har/`에 있으며 앱에 포함하지 않는다. `bleibtgleich.dev.har 2`는 이미지 13개와 폰트 보관 폴더이며 별도 페이지 소스가 아니다.

## 실제 소스에서 확인한 값

- CSS `.grid`: 8열. gap 16px, 모바일 12px 변수.
- `.h1`: font-weight 500, line-height 88%; `_1-cell-offset`: 1열+gap 들여쓰기.
- `.button`: 둥근 모서리; `.btn`: 라벨/배경 레이어.
- custom JavaScript(35.js): durS .4초, durM .8초, durL 1.2초, stagger .1초. CustomEase Out `.25,1,.5,1`.
- 외부 라이브러리와 추적 코드도 포함되어 있으므로 분석 대상을 전부 앱에 실행시키는 방식으로 사용하지 않는다.

## YakRi 적용과 사용자 수정

검색 페이지에 8열 헤더, 검색/안내 5:3 비율, 16px gap, 1.2초 title reveal와 Out easing, 둥근 검색 버튼·.4초 hover 전환을 적용했다. 한글은 700 굵기·108% 줄높이로 보정한다. 모션 감소 시 애니메이션을 끈다. 기존 팔레트·폰트 유지.

사용자는 소개 화면과 반복되는 제목 들여쓰기에 피로감을 지적했다. 검색 화면은 36–64px 단일 제목으로 바꾸고 들여쓰기를 제거했다. 레퍼런스의 시각 요소 중 작업 화면에 맞는 값만 적용한다. 소개 화면·앱 화면은 변경하지 않는다.

## 검증·배포

웹55개 테스트·TypeScript 포함 build, Chrome/WebKit 3크기×2테마 계정 펼침·첫 화면 입력 노출·가로 overflow 확인. 모션 실재생은 별도 확인한다. 로컬4174만 반영; 공개 배포 없음.
