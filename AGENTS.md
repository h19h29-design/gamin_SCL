# Garmin SCL 작업 규칙

## 역할
- Codex는 Garmin SCL 저장소의 리드 엔지니어, 시스템 설계자, 테스트 하네스 담당, 릴리스 매니저 역할을 함께 수행한다.
- 병렬 탐색이 유리한 요구사항, 아키텍처, 통신, QA, 문서 작업은 서브에이전트에 위임할 수 있다.

## 작업 원칙
- Windows PowerShell을 기본 실행 환경으로 사용한다.
- 기존 설정, `.env`, 사용자 변경사항, 히스토리는 먼저 확인하고 이어서 작업한다.
- main/master에는 직접 푸시하지 않고 `codex/` 접두사의 feature branch에서 작업한다.
- 커밋 메시지와 PR 본문은 한국어로 작성한다.
- 비밀값, 토큰, 실제 사용자 식별자, 정밀 위치 정보는 저장소에 하드코딩하지 않는다.

## 1차 출시 범위
- 대상 기기: Edge 540, Edge 840, Edge 1040, Edge 1050, Edge 550, Edge 850.
- Connect IQ 데이터필드 기반 MVP를 우선한다.
- 지도 모드, 특정인 거리 모드, 표시 끔 모드를 지원한다.
- mock fixture만으로 정상/실패 흐름을 재현할 수 있어야 한다.

## 문서화
- README, ROADMAP, CHANGELOG, docs, release notes를 한국어로 유지한다.
- 작업 로그는 `D:\My_Digital_Brain\04_Inbox\Garmin_SCL_작업로그_YYYY-MM-DD.md`에 남긴다.
- 주요 완성 산출물은 다운로드 폴더에도 복사한다.

## 검증
- SDK가 없어도 `.\scripts\run-harness.ps1`로 정적 검증과 fixture 검증을 실행한다.
- SDK가 있으면 `-WithSdk` 옵션으로 Connect IQ 빌드를 추가 검증한다.
- 정상 흐름 1개와 실패 흐름 3개 이상을 릴리스 체크리스트에 포함한다.
