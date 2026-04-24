# Garmin SCL 아키텍처

## 앱 형태

1차 MVP는 Connect IQ `datafield`로 시작한다. 라이딩 중 Edge 데이터 화면에 배치하기 쉽고, 지도 모드와 특정인 거리 모드를 한 화면 안에서 빠르게 전환할 수 있기 때문이다.

## 모듈 구조

```text
SclDataFieldView
  -> AppState
  -> SettingsStore
  -> MockGroupLocationClient
  -> ModeController
       -> MapModeRenderer
       -> TargetDistanceRenderer
       -> OffModeRenderer
```

## 레이아웃 전략

- Edge 540/840: small, 246 x 322
- Edge 1040: medium, 282 x 470
- Edge 550/850: large, 420 x 600
- Edge 1050: xlarge, 480 x 800

기기별 별도 화면을 먼저 늘리지 않고 `LayoutMetrics`에서 화면 크기를 읽어 공통 렌더러가 반응형으로 그린다.

## 통신 전략

Garmin 기기는 서버 상세를 알지 않는다. MVP에서는 `MockGroupLocationClient`가 그룹 위치 데이터를 제공하며, 이후 `HttpGroupLocationClient` 또는 phone bridge adapter로 교체한다.

```text
Garmin Data Field
  -> Phone Bridge
  -> Backend API
  -> Group Location Store
  -> Phone Bridge
  -> Garmin Data Field
```

## 상태 모델

- `DisplayMode`: map, target, off
- `SyncState`: idle, syncing, synced, empty, stale, timeout, no_gps, no_phone, server_error
- `RiderModel`: id, name, lat/lon, speed, heading, stale
- `TargetGap`: distance, bearing, ahead/behind, eta delta
