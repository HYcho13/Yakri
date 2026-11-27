# YakRi 약국 업무 Windows 시제품

Windows PC/POS 형태의 독립 Flutter 프로젝트다. 기본 화면은 가상 데이터이며 실제 사용자에게 전송하지 않는다. 별도 담당자 로그인 화면에서는 서버의 담당자 권한 확인 및 소속 약국·프로젝트 문의를 조회한다. 소속 약국의 재고 기록은 서버 권한 확인 후 첫 50개까지 조회한다. 응답 전송과 자동 안내는 구현하지 않았다. 서버가 제공하지 않는 응답 출처는 확인 불가로 표시한다.

인증 정보는 코드에 넣지 않는다. Windows 환경에 Flutter와 Visual Studio C++ 빌드 도구를 설치한 뒤 공개 설정 파일에 `SUPABASE_URL`과 `SUPABASE_PUBLISHABLE_KEY`만 준비하고 `flutter pub get`, `flutter run -d windows --dart-define-from-file=<설정파일>`, `flutter build windows --dart-define-from-file=<설정파일>`을 사용한다. URL은 HTTPS만 허용한다. 관리자 비밀키·service_role 키는 넣지 않는다. 이 앱의 세션은 프로세스 메모리에서만 사용하며, 비밀번호를 디스크에 저장하도록 구현하지 않았다.

이 macOS 환경에서는 Windows 실행 파일을 생성하거나 실행하지 않았다. 2026-11-19 기존 QA 담당자 로그인과 허용 약국 4곳의 문의 조회(총 29행), 일반 사용자 담당자 접근 거부를 서버에서 확인했다. 재고는 약국 4곳 중 1곳 조회 성공, 3곳 실패이며 실패 원인은 구분하지 않았다. Windows 실기기·소속 변경 경합은 검증 전이다. 현재 프로젝트 시연 문의 조회 RPC를 사용하므로 실제 약국 운영 환경이라고 설명하지 않는다. 유료 서비스는 추가하지 않았다.
