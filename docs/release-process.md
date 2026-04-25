# Garmin SCL 릴리스 절차

## 버전 규칙

- `0.1.0-alpha`: 최초 실행 구조와 하네스
- `0.2.0-alpha`: 지도 모드, 특정인 거리 모드, mock 검증
- `0.3.0-alpha`: 설정, 오류 처리, 문서화, 시뮬레이터 검증 안정화

## 릴리스 전 체크

- `.\scripts\run-harness.ps1 -Repeat 10` 통과
- `.\scripts\check-sdk.ps1`로 SDK 설치 여부 기록
- `.\scripts\resolve-ciq-env.ps1`로 Java/SDK 경로 확인
- `.\scripts\validate-webapp.ps1`로 모바일 웹앱 mock 검증
- 가능하면 6개 대상 기기별 SDK 빌드 통과
  - `edge540`
  - `edge840`
  - `edge1040`
  - `edge1050`
  - `edge550`
  - `edge850`
- README, ROADMAP, CHANGELOG 업데이트
- `docs/testing.md`의 수동 체크리스트 기록
- Obsidian 작업 로그 작성
- 릴리스 노트 작성

## Mock Alpha RC Gate

- resource XML이 모두 PowerShell XML 파서로 통과
- `manifest.xml`에 `entry="SclDataFieldApp"` 존재
- `settings.xml`의 `propertyKey`가 `properties.xml`의 property id와 일치
- fixture `caseId`와 파일명이 일치
- rider 좌표, 속도, heading, age 값 범위 통과
- retryable fixture에는 `retryAfterMs` 존재
- 정상 흐름 1개 이상, 실패/저하/안내 흐름 3개 이상 존재
- no GPS, no phone, timeout, server error, empty, no target, stale, friends hidden, display off 케이스 존재
- 모바일 웹 보기 전용과 위치 공유 fixture 존재
- 모바일 웹은 로그인 없이 팀 위치 보기와 내 위치 공유를 분리

## 브랜치 원칙

- main/master 직접 푸시 금지
- 기능 작업은 `codex/` 접두사 브랜치 사용
- 커밋은 의미 단위로 나누고 한국어 메시지 사용
