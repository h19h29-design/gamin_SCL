# Garmin SCL 릴리스 절차

## 버전 규칙

- `0.1.0-alpha`: 최초 실행 구조와 하네스
- `0.2.0-alpha`: 지도 모드, 특정인 거리 모드, mock 검증
- `0.3.0-alpha`: 설정, 오류 처리, 문서화, 시뮬레이터 검증 안정화

## 릴리스 전 체크

- `.\scripts\run-harness.ps1 -Repeat 3` 통과
- 가능하면 `.\scripts\run-harness.ps1 -WithSdk -Device edge840` 통과
- README, ROADMAP, CHANGELOG 업데이트
- `docs/testing.md`의 수동 체크리스트 기록
- Obsidian 작업 로그 작성
- 릴리스 노트 작성

## 브랜치 원칙

- main/master 직접 푸시 금지
- 기능 작업은 `codex/` 접두사 브랜치 사용
- 커밋은 의미 단위로 나누고 한국어 메시지 사용
