# 2차 출시 메모

## 추가 대상

- Edge 530
- Edge 830
- Edge 1030
- Edge 130 계열

## 예상 작업

- 저해상도/구형 기기 레이아웃 별도 검증
- API level 차이 조사
- 메모리와 draw call 예산 확인
- 지도 모드 정보량 축소 옵션
- 글꼴 크기와 숫자 표시 단축
- 구형 기기에서 통신 권한/동작 차이 확인

## 구조상 열어둔 지점

- 기기별 resourcePath 분리
- `LayoutMetrics` 기반 화면 크기 대응
- mock client와 실제 client 교체 가능 구조
- refreshProfile을 통한 네트워크 상태 시나리오 분리
