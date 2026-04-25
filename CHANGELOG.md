# 변경 기록

## [0.2.0-alpha] - 2026-04-25

### 추가

- Garmin SCL Connect IQ 데이터필드 MVP 초기 구조 추가
- Edge 540/840/1040/1050/550/850 대상 manifest 초안 추가
- 지도 모드와 특정인 거리 모드 렌더링 모듈 추가
- 설정 저장 모델, mock 그룹 위치 클라이언트, 위치/거리 계산 유틸 추가
- 정상/empty/timeout/no GPS/no target fixture 추가
- no phone, server error, stale rider, friends hidden, display off fixture 추가
- PowerShell 정적 검증, fixture 검증, 시나리오 검증 하네스 추가
- SDK 탐지 스크립트 추가
- Java/Connect IQ SDK 경로 자동 탐지 스크립트 추가
- Connect IQ 빌드 전용 PowerShell 스크립트 추가
- SDK 준비 문서 추가
- 모바일 웹 Team View mock 프로토타입 추가
- 모바일 웹 보기 전용/위치 공유 fixture 추가
- 모바일 웹 정적 검증 스크립트 추가
- 로컬 SCL API 서버 추가
- API 검증 스크립트와 API 실행 스크립트 추가
- Garmin Connect IQ `Communications.makeWebRequest()` 기반 그룹 위치 API 클라이언트 골격 추가
- `apiBaseUrl` 설정과 API 미설정 시 mock fallback 구조 추가
- 로컬 API 그룹 생성, 초대 링크, 보기/공유 access key 검증 흐름 추가
- Garmin 설정에 `groupId`와 `groupAccessKey` 추가
- 로컬 API JSON 파일 저장소와 재시작 후 그룹 유지 검증 추가
- 모바일 웹앱에 초대 링크, 공유 링크, Garmin 설정 복사 패널 추가
- Connect IQ Device Simulator smoke 스크립트 추가
- `package.json`, `Dockerfile`, `.env.example` 배포 후보 설정 추가
- 배포 설정 검증 스크립트 추가
- 기본 API 저장소를 SQLite `data/scl-store.db`로 전환
- 그룹 만료, 공유 세션 만료, 만료 데이터 cleanup 흐름 추가
- 릴리스 후보 검증 스크립트 추가

### 변경

- 빈 저장소에서 `codex/garmin-scl-mvp` 브랜치 기반 MVP 작업 구조로 전환
- 정적 검증이 resource XML, manifest entry, settings/property 참조, 런타임 문자열 인코딩을 검사하도록 강화
- fixture 검증이 caseId, 중복 rider, 좌표/속도/heading/age 범위, retry 규약을 검사하도록 강화
- `run-harness.ps1 -WithSdk`가 공통 빌드 스크립트를 사용하도록 변경
- 요구사항과 API 계약에 Wahoo/비Garmin 사용자의 모바일 웹 참여 흐름 반영
- 모바일 웹앱이 mock 상수 대신 로컬 API를 fetch하도록 변경
- Connect IQ 데이터필드 위치 공급자를 API 우선, mock fallback 구조로 변경
- API base URL 설정 입력 타입을 실제 URL 입력이 가능한 `url`로 정리
- 모바일 웹앱 기본 흐름을 access key 기반 초대 링크 구조로 변경
- 검증용 API 저장소를 `build/api-validation-store.json`으로 분리
- `run-harness.ps1`에 선택적 `-WithSimulator` 단계를 추가
- `run-harness.ps1`가 배포 후보 설정을 기본 검증하도록 변경
- 실제 그룹 조회에서 없는 groupId를 자동 생성하지 않도록 변경
- Node 요구 버전을 `>=24`로 정렬

### 수정

- GPS가 없을 때 mock 동기화가 `NO_GPS` 상태를 덮어쓰지 않도록 refresh guard 추가
- 손상된 settings XML과 런타임 문자열을 빌드 안정성이 높은 ASCII 문자열로 정리
- manifest에 `SclDataFieldApp` entry 속성 추가
- 인코딩이 깨진 테스트/릴리스 문서를 한국어로 재작성
- 인코딩이 깨진 요구사항/아키텍처/API 문서를 한국어로 재작성
- Garmin 리소스 파서가 읽을 수 있는 launcher icon PNG로 교체
- Edge 840 빌드 오류를 유발한 미지원 색상 상수 교체
- settings list 값을 숫자 backing value로 변경하고 앱 설정 매핑 추가
- Edge 540/840/1040/1050/550/850 SDK 빌드 통과 결과 기록
- 시뮬레이터 crash를 유발한 float bearing 정규화 로직 수정
- Edge 840 시뮬레이터 smoke 실행에서 신규 crash log 없음 확인
- API 요청 pending 상태가 오래 지속될 때 timeout 상태로 저하 처리되도록 보강
- access key 없이 그룹 위치 조회를 요청하면 401로 거부되도록 보강
- 공유 세션 업로드에 `shareSessionId`를 포함하도록 모바일 웹앱 보강
- 시뮬레이터가 실행 중이 아닐 때 smoke 스크립트가 명확한 안내를 출력하도록 처리
- API 서버가 `HOST`, `PORT`, `SCL_DATA_PATH` 환경 변수를 사용하도록 보강
- SDK 빌드 스크립트가 Garmin `monkeyc.bat`의 1GB 초기 heap 대신 낮은 Java heap으로 Monkeybrains를 직접 실행하도록 변경
- health 응답에 저장소 driver/schema/group 상태를 포함하도록 보강

### 알려진 이슈

- 1차 대상 기기 SDK 빌드는 통과했지만 Device Simulator 화면 검증은 아직 필요함
- launcher icon은 MVP placeholder 상태이며 실제 스토어 제출용 자산으로 교체 필요
- 운영 휴대폰 bridge/backend 구현체는 아직 로컬 API와 인터페이스 단계
- 실제 API base URL 배포, 운영 DB, 운영 인증은 다음 단계에서 추가 필요
- 현재 세션에서 `D:\My_Digital_Brain\04_Inbox` 경로가 존재하지 않아 Obsidian CLI vault의 `04_Inbox`와 저장소/다운로드 폴더에 작업로그를 기록함
