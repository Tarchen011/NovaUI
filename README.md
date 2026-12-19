# NovaUI

UI library สำหรับ Roblox (เขียนด้วย `Instance.new` ล้วน ไม่มี dependency ภายนอก) — หลายธีมสี, ไอคอน, tooltip, modal, toast, บันทึก config อัตโนมัติ, รองรับฟอนต์ Espial แบบใส่เอง

## ไฟล์ในโปรเจกต์

| ไฟล์ | หน้าที่ |
|---|---|
| `NovaUI.luau` | ตัว library ล้วน ๆ (จบด้วย `return NovaUI`) |
| `NovaUI_Demo.luau` | ตัวอย่างการใช้งานเต็มรูปแบบ (โหลด `NovaUI.luau` แล้วสร้างหน้าต่างเดโม) |
| `README.md` | เอกสารนี้ |
| `LICENSE` | MIT License |

> ต้องมี executor ที่มี `writefile`, `readfile`, `isfile`, `getcustomasset`, `makefolder` (ใช้โหลดไอคอน/ฟอนต์เสริม/คอนฟิก) ถ้าไม่มีจะข้ามไอคอน PNG และใช้ฟอนต์ BuilderSans

---

## วิธีโหลด

**Executor (ไฟล์ใน workspace):**
```lua
local NovaUI = loadstring(readfile("NovaUI.luau"))()
```
หรือจาก URL:
```lua
local NovaUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Tarchen011/NovaUI/main/NovaUI.luau"))()
```
**ModuleScript:** วางเนื้อหา `NovaUI.luau` ใน ModuleScript แล้ว `local NovaUI = require(path.to.NovaUI)`

**รันเดโม:** วาง `NovaUI.luau` ไว้ใน workspace ของ executor แล้ว execute `NovaUI_Demo.luau` (หรือแก้ `LIB_PATH` ด้านบนของไฟล์เดโมเป็น path ใน workspace / raw GitHub URL เช่น `https://raw.githubusercontent.com/Tarchen011/NovaUI/main/NovaUI.luau` ก็ได้ — ถ้าไม่ตั้งอะไร เดโมจะลองหา `NovaUI.luau` ใน workspace ก่อน แล้วค่อยดึงจาก raw GitHub URL นี้ให้อัตโนมัติ)

หรือรันเดโมจาก URL ตรง ๆ:
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Tarchen011/NovaUI/main/NovaUI_Demo.luau"))()
```

> executor ส่วนใหญ่ (เช่น Real) ไม่อนุญาตให้ `readfile` อ่าน path นอก workspace — ให้ copy `NovaUI.luau` เข้า workspace ก่อน หรือใช้ URL กับ `game:HttpGet` ผ่าน `LIB_PATH`

---

## เริ่มต้นอย่างเร็ว

```lua
local NovaUI = loadstring(readfile("NovaUI.luau"))()

local Window = NovaUI:CreateWindow({
    Title = "My Panel",
    Subtitle = "v1.0",
    ToggleKey = Enum.KeyCode.RightShift,
    Config = "novaui/my_config.json", -- เปิด autosave/load (ไม่ใส่ = ไม่บันทึก)
    Theme = "midnight",
    MaxToasts = 4,
})

local tab = Window:AddTab("Main", { Icon = "★" })
local section = tab:AddSection("General")

section:AddToggle({
    Name = "Enable",
    Default = false,
    Tooltip = "เปิด/ปิดการทำงาน",
    Callback = function(v) print("toggle:", v) end,
})

section:AddSlider({
    Name = "Volume",
    Min = 0, Max = 100, Step = 1, Default = 50, Suffix = "%",
    Callback = function(v) print("volume:", v) end,
})

Window:Notify({ Type = "success", Title = "พร้อมใช้งาน", Text = "NovaUI โหลดสำเร็จ" })
```

---

## Elements (เรียกผ่าน `Section`)

| ฟังก์ชัน | ตัวเลือกสำคัญ | หมายเหตุ |
|---|---|---|
| `AddButton(opts)` | `Name`, `Description`, `Callback`, `Icon`/`Image` | คืน `{ Instance, SetName }` |
| `AddToggle(opts)` | `Name`, `Default`, `Callback`, `Tooltip` | คืน control (`Set/Get/Reset`) |
| `AddSlider(opts)` | `Name`, `Min`, `Max`, `Step`, `Default`, `Decimals`, `Suffix`, `Format`, `Callback` | คลิกตัวเลขเพื่อพิมพ์ค่าเองได้; `control:Edit()` เปิดช่องพิมพ์จากโค้ด |
| `AddDropdown(opts)` | `Name`, `Items`, `Default`, `Placeholder`, `Searchable`, `Multi`, `SearchPlaceholder`, `NoResultsText` | single/multi + ช่องค้นหา; `Get()` คืนค่า หรือตารางรายการที่เลือก (multi) |
| `AddInput(opts)` | `Name`, `Default`, `Placeholder`, `Password`, `Callback` | `Password = true` ซ่อนเป็น `•••` + ปุ่ม Show/Hide (ไม่บันทึกลง config) |
| `AddKeybind(opts)` | `Name`, `Default`, `Callback` | คลิกแล้วกดปุ่มใหม่เพื่อบันทึก, Esc = ยกเลิก |
| `AddColorPicker(opts)` | `Name`, `Colors`, `Default`, `Callback` | คืน `Color3` |
| `AddSegmented(opts)` | `Name`, `Items`, `Default`, `Width`, `Callback` | ปุ่มสลับแบบเม็ดสีเลื่อน |
| `AddProgressBar(opts)` | `Name`, `Default`/`Value`, `Min`, `Max`, `Suffix`, `Decimals`, `Format` | `control:Set(v, animated)` / `Get()` |
| `AddParagraph(opts)` | `{ Title, Text }` หรือ string | ข้อความอธิบาย |
| `AddDivider()` | – | เส้นคั่น |

### ไอคอน
- ทุก element รับ `Icon = "★"` (ตัวอักษร/emoji) หรือ `Image = "rbxassetid://123..."` (หรือ custom asset URL)
- `AddTab(name, icon)` และ `AddSection(title, icon)` รับ string หรือ `{ Icon = "...", Image = "..." }`
- ไอคอนในตัว (Lucide, ISC License — lucide.dev): `NovaUI.Icons.house`, `NovaUI.Icons.interface`, `NovaUI.Icons.info`
- โหลดไอคอนฝังตัวอื่น: `NovaUI.LoadIcon("house")`

### สถานะ control
ทุก control คืนตาราง `{ Instance, Set(value, silent), Get(), Reset() }` (บางตัวมีเมธอดพิเศษ เช่น `Edit()` ของ slider, `Open()/Close()` ของ dropdown)

---

## Window methods

| เมธอด | คำอธิบาย |
|---|---|
| `Window:AddTab(name, icon)` | เพิ่มแท็บ (แท็บแรกถูกเลือกอัตโนมัติ) |
| `Window:Notify(opts)` | toast: `{ Type = "info"\|"success"\|"warning"\|"error", Title, Text, Duration, Icon, Image }` (`Duration = 0` ค้างถาวร) |
| `Window:Confirm(opts)` | modal: `{ Title, Text, ConfirmText, CancelText, Danger, HideCancel, OnYes, OnNo }` → คืน `{ Close(result), Instance }` |
| `Window:AddTooltip(target, text)` | แปะ tooltip กับ GuiObject ใดก็ได้ (element ใช้ `Tooltip = "..."` ได้เลย) |
| `Window:SetAccent(color)` | เปลี่ยนสี accent |
| `Window:SetTheme(name)` / `GetTheme()` | เปลี่ยนธีมทั้ง UI ทันที |
| `Window:SetOpacity(v, animated)` / `GetOpacity()` | ความโปร่งใส 0–0.85 |
| `Window:SetSize(w, h)` / `GetSize()` | ปรับขนาดหน้าต่างจากโค้ด (ค่าเริ่มต้น 720×480; ขั้นต่ำ 540×360) |
| `Window:SaveConfig()` / `LoadConfig(applyCallbacks)` / `ResetConfig()` | จัดการ config |
| `Window:Toggle()`, `Open()`, `Close()`, `SetMinimized(bool)`, `Destroy()` | ควบคุมหน้าต่าง |

---

## ธีมสี (Themes)

เปลี่ยนได้ทั้งตอนสร้าง (`Theme = "..."`) หรือสด ๆ ด้วย `Window:SetTheme("...")`
บันทึกลง config อัตโนมัติและคืนค่าได้ผ่าน `LoadConfig`

| ชื่อ | ลุค |
|---|---|
| `midnight` | ปกติ — ดำม่วง (ค่าเริ่มต้น) |
| `daylight` | สว่าง — ขาว/เทาอ่อน + น้ำเงิน |
| `contrast-yellow` | ตัดกัน ดำ × เหลือง |
| `contrast-cyan` | ตัดกัน ดำ × ฟ้า |
| `contrast-red` | ตัดกัน ดำ × แดง |
| `contrast-green` | ตัดกัน ดำ × เขียว |
| `contrast-white` | ตัดกัน ดำ × ขาว |

ดูรายการทั้งหมด: `NovaUI.ThemeOrder` / สำรวจสีใน `NovaUI.Themes[name]`

---

## Config

```lua
local Window = NovaUI:CreateWindow({
    Config = "novaui/demo_config.json", -- หรือ Config = true → "novaui/config.json"
})
```
- บันทึกอัตโนมัติ (debounce ~0.35 วิ) เมื่อค่าเปลี่ยน + บันทึกตอน `Destroy`
- บันทึก: ค่า control ทุกตัว (ยกเว้นช่องรหัสผ่าน), ธีม, สี accent, ความโปร่งใส, ตำแหน่งหน้าต่าง, ตำแหน่ง mini pill
- โหลดอัตโนมัติหลังสร้าง UI เสร็จ (`task.defer`) และเรียก callback ให้ค่าเก่ามีผลจริง
- ปุ่ม/โค้ดเรียก `Window:ResetConfig()` เพื่อคืนค่าเริ่มต้นทั้งหมด
- ใช้ `Flag = "key"` ในแต่ละ element เพื่อกำหนดคีย์เองได้ (ไม่ใส่จะ derive จาก ชื่อแท็บ/หัวข้อ/ชื่อ element)

```lua
section:AddSlider({ Name = "FOV", Flag = "camera.fov", Min = 70, Max = 120, Default = 70 })
```

---

## หมายเหตุ

- หน้าต่างเป็น `CanvasGroup` + `UIScale` มีอนิเมชันเปิด/ปิด/ย่อ, mini pill ลากย้ายได้, auto-fit ตามขนาดจอ, ลากด้วย mouse หรือ touch
- **ปรับขนาดหน้าต่างได้:** ลากขอบทั้ง 4 ด้านหรือมุมทั้ง 4 (รองรับ mouse/touch) หรือใช้ `Window:SetSize(w, h)` — กำหนดขอบเขตได้ผ่าน options `MinWidth`, `MinHeight`, `MaxWidth`, `MaxHeight` และขนาด/ตำแหน่งถูกบันทึกลง `Config` อัตโนมัติ
- `Config` ใช้ `writefile/readfile` ของ executor — ไฟล์จะอยู่ใน workspace ของ executor (`novaui/...`)
- ฟอนต์เริ่มต้นคือ **BuilderSans** ของ Roblox — ถ้าต้องการ **Espial Regular 15** (ฟอนต์ฟรีสำหรับใช้ส่วนตัวจาก VPcreativeshop ไม่ได้แจกใน repo นี้) ให้วางไฟล์ `Espial-Regular15.ttf` ไว้ที่ `novaui/Espial-Regular15.ttf` ใน workspace ของ executor แล้วไลบรารีจะโหลดให้อัตโนมัติ
- ไอคอนแท็บ **Lucide** (`house`, `sliders-horizontal`, `info`) — ISC License, https://lucide.dev/icons/
- รายละเอียดเพิ่มเติมดูตัวอย่างจริงได้ที่ `NovaUI_Demo.luau`

## License

โค้ดของโปรเจกต์นี้อยู่ภายใต้ **MIT License** — ดูไฟล์ [`LICENSE`](LICENSE)
