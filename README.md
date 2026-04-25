# Garmin SCL

Garmin SCL은 로드자전거 라이딩 중 Garmin Edge 기기 안에서 동료 라이더의 위치와 특정 대상과의 거리 차이를 확인하기 위한 Connect IQ 데이터필드 MVP입니다.

핵심 전제는 Edge 기기끼리 직접 통신하지 않는 것입니다. Garmin 기기는 내 위치와 화면 표시를 담당하고, 그룹 위치 동기화는 휴대폰/서버 경유 구조로 분리합니다. 현재 저장소는 실제 서버 없이 mock fixture와 PowerShell 하네스로 기본 흐름을 재현하는 단계입니다.

## 1차 출시 범위

- 지원 대상: Edge 540, Edge 840, Edge 1040, Edge 1050, Edge 550, Edge 850
- 지도 모드: 내 위치 중심의 상대 위치 미니맵과 친구 마커 표시
- 특정인 거리 모드: 선택한 1명과의 거리, 앞/뒤 여부, 추정 도달 시간 구조 표시
- 모바일 웹 Team View: Wahoo/비Garmin 사용자가 폰에서 위치 공유 또는 보기 전용으로 참여
- 설정: 표시 모드, 친구 표시, 비교 대상, 갱신 옵션
- 오류 처리: no GPS, no phone, timeout, empty riders, no target, stale rider
- 검증: mock fixture 기반 정상 흐름 1개와 실패/저하 흐름 3개 이상

## 제외 범위

- Edge 530/830/1030/130 계열 최적화
- 구형 기기 전용 레이아웃
- 실제 운영 서버 완전 배포
- 상용 배포 자동화 전체 완성
- 별도 모바일 앱 구현

## 빠른 시작

PowerShell에서 실행합니다.

```powershell
.\scripts\run-harness.ps1
```

로컬 API와 모바일 Team View 실행:

```powershell
.\scripts\start-api.ps1
```

브라우저에서 열기:

```text
http://127.0.0.1:8787/?group=mockhanriver&key=mockviewkey
```

Garmin 데이터필드의 `SCL API base URL` 설정에 운영 또는 로컬 터널 URL을 입력하면 API 조회를 우선 사용합니다. 함께 `SCL group ID`와 `SCL group access key`를 넣으면 해당 그룹 위치를 조회합니다. 이 값을 비워 두면 mock fixture로 동작하므로 서버 없이도 지도 모드와 특정인 거리 모드를 검증할 수 있습니다.

웹앱에서 새 그룹을 만들면 초대 링크, 위치 공유 링크, Garmin 설정값이 표시됩니다. 로컬 API는 기본적으로 SQLite 파일인 `data/scl-store.db`에 그룹/세션을 저장하며 이 파일은 커밋하지 않습니다.

반복 검증:

```powershell
.\scripts\run-harness.ps1 -Repeat 5
```

Connect IQ SDK와 developer key가 있는 경우:

```powershell
$env:CIQ_HOME = "C:\Garmin\ConnectIQ"
.\scripts\run-harness.ps1 -WithSdk -Device edge840
```

시뮬레이터 smoke까지 확인하려면 Connect IQ simulator를 먼저 실행한 뒤 진행합니다.

```powershell
& "$env:CIQ_HOME\bin\connectiq.bat"
.\scripts\run-harness.ps1 -WithSdk -WithSimulator -Device edge840
```

`developer_key.der`는 로컬에만 두고 커밋하지 않습니다.

## 프로젝트 구조

```text
source/
  data/        위치/그룹 데이터 공급자
  modes/       지도 모드와 특정인 거리 모드 렌더러
  settings/    Connect IQ 설정 저장/로드
  state/       앱 상태, rider, sync, target gap 모델
  ui/          색상, 레이아웃 메트릭, UI primitive
  util/        거리/방위각/시간 포맷 유틸
fixtures/
  group-location/ mock 정상/실패 시나리오
scripts/
  run-harness.ps1 SDK 없는 검증과 선택적 SDK 빌드
webapp/
  모바일 Team View mock 프로토타입
backend/
  로컬 SCL API 서버
docs/
  요구사항, 아키텍처, API, 테스트, 릴리스 문서
```

## 검증 기준

현재 기본 검증은 Connect IQ SDK가 없어도 실행됩니다.

- `manifest.xml` 대상 기기 확인
- Monkey C 핵심 모듈 존재 확인
- fixture JSON 필수 필드와 값 범위 확인
- 정상 거리 계산 시나리오 확인
- timeout/no GPS/no target/empty 상태 재현 확인
- 모바일 웹 보기 전용/위치 공유 fixture 확인
- 로컬 API health/viewer/share-session/location-sync 검증
- 그룹 생성/초대 링크/access key 실패 흐름 검증
- API 서버 재시작 후 그룹 저장소 유지 검증
- 선택적 Device Simulator smoke 스크립트
- 배포 후보 설정 검증
- 비밀값 하드코딩 패턴 탐지

## 배포 후보

현재 서버는 `npm start` 또는 Docker로 실행할 수 있는 단일 Node 서비스입니다. 자세한 내용은 [docs/deployment.md](./docs/deployment.md)에 정리했습니다.

최근 실행 결과는 [TEST_RESULTS.md](./TEST_RESULTS.md)에 기록합니다.

릴리스 후보 게이트:

```powershell
.\scripts\validate-release.ps1
```

SDK 전체 빌드까지 포함하려면:

```powershell
.\scripts\validate-release.ps1 -WithSdk
```

## 현재 버전

현재 목표 버전은 `0.2.0-alpha`입니다. 지도 모드와 특정인 거리 모드가 mock 기준으로 검증되는 MVP 구조를 의미합니다.

## 다음 단계

- 운영 API 배포 후보 연결
- 그룹/세션 저장소를 SQLite 또는 외부 DB로 교체
- Garmin Device Simulator에서 Edge 840 기준 화면 확인
- Edge 1050/550/850 대형 화면 메트릭 보정
- 모바일 웹앱 배포 후보 환경 연결
- 휴대폰 bridge와 실제 backend access key 주입 방식 확정
- 2차 출시에서 Edge 530/830/1030/130 계열 대응 검토
