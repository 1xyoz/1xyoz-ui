# 1xyoz UI v2

Roblox 실행기용 UI 라이브러리. Unnamed Enhancements가 쓰는 Linoria 스타일 창(가운데 제목, 탭 줄, 좌/우 그룹박스, Code 폰트) 위에
움직이는 4K 배경을 깔았음. v1 API를 그대로 유지하므로 v1으로 만든 스크립트(BaseballHelper 등)는 수정 없이 동작함.

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/1xyoz/1xyoz-ui/main/main.lua"))()
local Window = Library:CreateWindow()          -- 이미 있으면 그 창을 반환 (로드 시 'main' 탭이 자동 생성됨)
local Tab = Window:AddTab("esp")
local Box = Tab:AddLeftGroupbox("Enemy ESP")
Box:AddToggle("Esp", { Text = "Enable ESP", Default = true, Callback = function(v) end })
Box:AddSlider("Dist", { Text = "Max Distance", Min = 0, Max = 5000, Default = 1500, Rounding = 0 })
Box:AddDropdown("BoxType", { Text = "Box Type", Values = { "Corner", "Full" }, Default = "Corner" })
Box:AddColorPicker("Color", { Text = "Color", Default = Color3.fromRGB(255, 0, 0) })
Box:AddInput("Name", { Text = "Config name", Placeholder = "..." })
Box:AddButton("Unload", function() Library:Unload() end)
Library.Toggles.Esp:OnChanged(function(v) end)
```

## API
| 대상 | 내용 |
|---|---|
| `Library` | `CreateWindow`, `Toggle`, `Unload`, `SetMotion(bool)`, `Toggles`, `Options`, `ScreenGui`, `Window`, `ToggleKeybind`(기본 없음) |
| `Window` | `AddTab`, `ShowTab(tab or 이름)`, `SetVisible`, `Toggle`, `SetTitle`(v1처럼 고정), `SetWindowTitle`, `Holder`, `ToggleButton`, `Tabs` |
| `Tab` | `AddLeftGroupbox`, `AddRightGroupbox`, `AddGroupbox{Name, Side}`, `ShowTab`, `Left`, `Right`, `Page` |
| `Groupbox` | `AddToggle`, `AddSlider`, `AddButton`, `AddDropdown`(`Multi`), `AddInput`(`Finished`, `Numeric`, `MaxLength`), `AddColorPicker`, `AddLabel`, `AddDivider`, `AddBlank`, `Instance` |
| 위젯 | `Value`, `SetValue`, `OnChanged`, 드롭다운 `SetValues`, 라벨/버튼 `SetText` |

키바인드는 기본으로 꺼져 있음. BaseballHelper처럼 호스트 스크립트가 직접 `Window:Toggle()`을 키에 묶기 때문 (둘 다 켜면 한 번 누를 때 두 번 토글됨).
필요하면 `Library.ToggleKeybind = Enum.KeyCode.RightShift`.

## 배경
- `assets/bg_ogjg3l.jpg`: 4000x2250 baseline JPEG, 2,950,416 bytes. 원본 [wallhaven ogjg3l](https://wallhaven.cc/w/ogjg3l) (4000x2250 PNG).
- `assets/glow.png`: 랜턴 불빛용 256x256 방사형 알파 그라데이션 (직접 생성).
- 첫 실행 때 내려받아 실행기 폴더 `1xyoz-ui/`에 저장하고, 크기와 파일 시그니처를 확인한 뒤 `getcustomasset`으로 불러옴. 다음부터는 캐시를 사용.
- 움직임: 천천히 확대/이동(Ken Burns), 포인터/터치 방향 패럴랙스, 랜턴 깜빡임, 눈 입자 36개. 창이 숨겨지면 멈춤. `Library:SetMotion(false)`로 끌 수 있음.
- `getcustomasset`이 없거나 다운로드가 실패하면 배경 없이 원래 Linoria 어두운 테마로 표시.

## 설정 (`main.lua` 상단 `CONFIG`, 또는 로드 전에 `getgenv().OneXyozUIOptions`)
```lua
getgenv().OneXyozUIOptions = {
    ToggleButton = { Position = UDim2.fromOffset(12, 61) },
    Background = { Motion = { Snow = 0 } },     -- 지정한 키만 덮어씀 (같은 타입일 때만)
    AssetBase = "https://raw.githubusercontent.com/1xyoz/1xyoz-ui/<브랜치>/assets/",
}
```

## 측정된 값 / 미측정 값
| 항목 | 상태 |
|---|---|
| 창 크기 550x600, 레이아웃 | 기기의 `unnamed/da hood/cache/1_test-branch.lua`(Linoria) `CreateWindow`에서 읽음 |
| 액센트 색 (83,117,180) | 스트리밍 스크린샷(JPEG)에서 샘플링, 근사값 |
| 화면 토글 버튼 위치 | **미측정**. Unnamed Enhancements 메인 스크립트에 있음. 지금은 v1 위치 (12, 61) |
| 기기별 스케일 공식 | **미측정**. 지금은 화면 92%x90%에 맞추고 터치 기기 최대 1.30, PC 최대 1.0, 최소 0.70 |
| 입력 좌표계 | Delta/Android에서 측정: `InputObject.Position`과 `AbsolutePosition`은 같은 좌표계 (상단바 58 제외) |
