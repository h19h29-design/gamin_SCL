# Garmin SCL 테스트 방법

## SDK 없는 검증

PowerShell에서 실행한다.

```powershell
.\scripts\run-harness.ps1
```

릴리스 후보 검증:

```powershell
.\scripts\validate-release.ps1
```

반복 실행:

```powershell
.\scripts\run-harness.ps1 -Repeat 5
```

검증 항목:

- 필수 파일과 폴더 존재
- manifest 대상 기기 등록
- manifest `entry`와 resource XML 파싱
- settings/property 참조 일관성
- Monkey C 핵심 모듈 존재
- 런타임 소스의 비ASCII 문자열 차단
- fixture JSON 구조와 값 범위
- 정상 흐름 거리 계산
- timeout/no GPS/no target/empty 상태
- 모바일 웹 보기 전용/위치 공유 흐름
- 로컬 API health/viewer/share-session/location-sync 흐름
- 그룹 생성/초대 링크/access key 실패 흐름
- SQLite API 서버 재시작 후 그룹 저장소 유지 흐름
- 알 수 없는 그룹 404, 만료 그룹 410, 만료 공유 세션 410 흐름
- 만료 그룹/세션 cleanup 흐름
- `package.json`, `Dockerfile`, `.env.example` 배포 후보 설정
- 비밀값 하드코딩 패턴

## Fixture Matrix

| caseId | 표시 모드 | 갱신 옵션 | sync.state | 기대 지도 상태 | 기대 거리 상태 | 확인 포인트 |
|---|---|---|---|---|---|---|
| `happy_path` | map | normal | synced | show_friends | show_distance | 기본 지도와 대상 거리 |
| `empty_group` | map | normal | empty | empty | no_target | 동료 없음 안내 |
| `network_timeout` | map | timeout | timeout | degraded | degraded | timeout degraded UI |
| `no_gps` | target | normal | no_gps | degraded | no_gps | GPS 대기 상태 |
| `no_target` | target | normal | synced | show_friends | no_target | 비교 대상 없음 |
| `no_phone_offline` | map | offline | no_phone | degraded | degraded | 휴대폰 bridge 없음 |
| `server_error` | map | normal | server_error | degraded | degraded | 서버 오류와 재시도 |
| `stale_rider` | map | normal | synced | show_friends_with_stale_filtered | show_distance | 오래된 rider 필터 |
| `friends_hidden` | map | normal | synced | friends_hidden | show_distance | 친구 마커 숨김 |
| `display_off` | off | normal | synced | off | off | 표시 끔 |

## SDK 빌드 검증

Garmin Connect IQ SDK와 developer key가 있는 로컬에서만 실행한다.

```powershell
$env:CIQ_HOME = "C:\Garmin\ConnectIQ"
.\scripts\run-harness.ps1 -WithSdk -Device edge840
```

SDK 발견 여부만 확인:

```powershell
.\scripts\check-sdk.ps1
```

Java/SDK 경로를 현재 PowerShell 세션에 반영하는 명령 출력:

```powershell
.\scripts\resolve-ciq-env.ps1 -EmitPowerShell
```

SDK가 설치된 뒤 빌드만 직접 실행:

```powershell
.\scripts\build-ciq.ps1 -Device edge840 -DeveloperKey "C:\path\to\developer_key.der"
```

`build-ciq.ps1`는 Garmin SDK의 기본 `monkeyc.bat`가 1GB 초기 heap을 잡는 문제를 피하기 위해 Monkeybrains Java 클래스를 직접 실행하고 기본 heap을 `-Xms64m -Xmx512m`으로 제한한다.

릴리스 후보에서는 가능한 경우 아래 대상 기기를 모두 빌드한다.

```powershell
foreach ($device in @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")) {
    .\scripts\run-harness.ps1 -WithSdk -Device $device
}
```

## 수동 시뮬레이터 체크리스트

시뮬레이터 smoke 스크립트:

```powershell
& "$env:CIQ_HOME\bin\connectiq.bat"
.\scripts\smoke-simulator.ps1 -Device edge840
```

전체 하네스에 포함하려면 시뮬레이터를 먼저 실행한 뒤 다음을 사용한다.

```powershell
.\scripts\run-harness.ps1 -WithSdk -WithSimulator -Device edge840
```

- Edge 840 기준 지도 모드가 뜬다.
- Lee/Kim mock rider가 지도에 표시된다.
- 친구 표시 off에서 마커가 숨겨진다.
- 특정인 거리 모드에서 Lee 거리와 앞/뒤가 표시된다.
- target 없음에서 안내 문구가 나온다.
- timeout refreshProfile에서 서버 응답 지연 메시지가 나온다.
- no GPS 상태에서 앱이 멈추지 않는다.
- display off 상태에서 라이딩 화면을 비운다.
- 재실행 후 설정값이 유지된다.

## 현재 검증 한계

현재 작업 환경에서는 Connect IQ SDK와 developer key를 탐지해 1차 대상 기기 SDK 빌드를 통과했다. `smoke-simulator.ps1`는 추가되었지만, 현재 자동 실행에서는 시뮬레이터가 미실행 상태라 안내 메시지까지만 확인했다. Device Simulator 수동 화면 검증과 실제 Garmin Connect Mobile 경유 네트워크 응답 검증은 아직 남아 있다.
