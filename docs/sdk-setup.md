# Garmin Connect IQ SDK 준비

## 현재 확인된 상태

- Windows PowerShell 환경
- JDK 21 설치 완료: `C:\Program Files\Eclipse Adoptium\jdk-21.0.10.7-hotspot\`
- Garmin SDK Manager 다운로드 완료: `C:\Users\h19h2\Downloads\connectiq-sdk-manager\sdkmanager.exe`
- Connect IQ SDK 자체는 아직 미설치 또는 active SDK 미설정 상태

## SDK Manager 실행

PowerShell에서 실행:

```powershell
& "$env:USERPROFILE\Downloads\connectiq-sdk-manager\sdkmanager.exe"
```

SDK Manager에서 수행할 일:

- Garmin 계정으로 로그인
- 최신 Connect IQ SDK 설치
- 설치한 SDK를 active SDK로 지정
- Edge 540, Edge 840, Edge 1040, Edge 1050, Edge 550, Edge 850 device definitions 다운로드

## 환경 확인

SDK Manager 설정 후 새 PowerShell에서 실행:

```powershell
.\scripts\check-sdk.ps1
.\scripts\resolve-ciq-env.ps1
```

`CiqFound`가 `True`가 되면 빌드 가능 상태다.

## Developer Key

VS Code Garmin Monkey C 확장에서 생성하는 방법이 가장 안전하다.

1. VS Code에서 Garmin Monkey C 확장 설치
2. `Ctrl+Shift+P`
3. `Monkey C: Generate a Developer Key`
4. 생성된 `developer_key.der`를 안전한 위치에 백업

저장소 루트에 `developer_key.der`를 둘 수 있지만 `.gitignore`에 포함되어 있으므로 커밋되지 않는다.

## 빌드

```powershell
.\scripts\build-ciq.ps1 -Device edge840 -DeveloperKey "C:\path\to\developer_key.der"
```

하네스까지 함께 실행:

```powershell
.\scripts\run-harness.ps1 -WithSdk -Device edge840
```

대상 기기 전체:

```powershell
foreach ($device in @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")) {
    .\scripts\run-harness.ps1 -WithSdk -Device $device
}
```
