# sparks.nvim

[![CI](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml)
[![Neovim](https://img.shields.io/badge/Neovim-0.10%2B-57A143?logo=neovim)](https://neovim.io/)
[![License](https://img.shields.io/github/license/wsgggws/sparks.nvim)](LICENSE)

基于物理粒子的 Neovim 输入反馈插件。动画可以固定在右侧或跟随真实光标，继承当前
语法颜色，支持 Combo、编辑器事件反馈和用户自定义特效，同时不会阻塞输入。

默认开启新动画、编辑反馈、短语彩蛋、小精灵、能量条和透明避让，安装后即可体验。
每项都可显式关闭；默认位置仍为右中，声音沿用默认关闭。

[English](README.en.md)

![sparks.nvim 光标粒子演示](assets/demo.gif)

## 主要特性

- 默认固定在右侧中部，也可固定在右上、右下或跟随光标。
- 光标模式的空白区域完全透明，不再用矩形背景遮挡代码。
- 内置 `subtle`、`power`、`zen`、`streamer` 四套风格预设。
- 正确处理中文、符号、Emoji 的显示宽度和高亮位置。
- 提供稳定的 `emit()` 和 `register_effect()` 公共接口。
- 可在保存、诊断错误清零、测试成功时触发反馈。
- Treesitter 智能着色、Combo 热度、屏幕震动和跨平台可选音效。
- 自适应窗口尺寸、粒子数量上限和自动停止的渲染循环。
- 烟花、涟漪、星轨、樱花、聚字与删除碎屑，以及可交互的效果画廊。
- 可选的复制、粘贴、撤销和搜索反馈，短语彩蛋、项目主题与待机小精灵。

## 要求与安装

- Neovim 0.10 或更高版本。
- Treesitter parser 是可选项；缺少时自动使用后备颜色。
- 声音默认关闭，可选使用 `afplay`、`paplay`、`aplay`、`ffplay`、
  PowerShell 或 `canberra-gtk-play`。

使用 lazy.nvim：

```lua
{
  "wsgggws/sparks.nvim",
  event = "VeryLazy",
  opts = {
    preset = "power",
  },
}
```

使用 Neovim 内置包加载器或其他插件管理器时：

```lua
require("sparks").setup()
```

## 风格预设

| 预设 | 风格 | FPS | 粒子上限 | 删除反馈 | 震动 |
| --- | --- | ---: | ---: | --- | --- |
| `subtle` | 克制、轻微闪烁 | 24 | 80 | 关闭 | 关闭 |
| `power` | 平衡、有打击感 | 30 | 180 | 开启 | 开启 |
| `zen` | 缓慢飞雪和气泡 | 20 | 60 | 关闭 | 关闭 |
| `streamer` | 适合录屏和直播 | 60 | 400 | 开启 | 开启 |

显式配置会覆盖预设：

```lua
require("sparks").setup({
  preset = "subtle",
  position = "cursor",
  render = {
    radius = 5,
    avoid_completion_menu = true,
    transparent = true,
    show_text = false,
    combo_position = "top",
    safe_radius = { x = 1, y = 0 },
    offset = { x = 2, y = 1 },
  },
  max_particles = 100,
})
```

运行 `:SparksPreview` 打开交互画廊；`:SparksTest` 仍可依次播放全部已注册特效。

## 新动画与效果画廊

| 效果名 | 表现 |
| --- | --- |
| `firework` | 升起、绽放、余烬渐隐 |
| `ripple` | 向外扩散的细光环 |
| `orbit` | 星点绕行，再沿切线散开 |
| `sakura` | 横向摇摆的花瓣 |
| `constellation` | 散点汇成 `text` 中的文字，再散开，支持中文 |
| `debris` | 文字碎屑下落；输入模式删除反馈会使用实际删掉的字符 |

```lua
require("sparks").emit({ effect = "constellation", text = "玥", throttle = false })
require("sparks").play("celebrate")
```

画廊使用 `j/k` 选择效果、`Enter` 重播、`p` 切换预设、`l` 切换位置、`+/-` 调整粒子上限、
`[/]` 调整时长、`</>` 调整速度、`y` 复制配置、`q` 或 `Esc` 退出。预览只临时调整参数，
退出后恢复原配置，复制的配置可手动并入自己的 `opts`，不用替换私人 `triggers`。
画廊需要至少 60 列、20 行；小窗口可使用 `:SparksTest`。

## 常用配置

以下常用选项属于稳定的 v1 配置接口。插件会先应用预设，再用显式配置覆盖预设；
完整配置参考见 `:help sparks-config`。

```lua
require("sparks").setup({
  enabled = true,
  preset = "power",
  position = "right-center", -- top-right、right-center、bottom-right 或 cursor
  duration = 1200,
  throttle = 30,
  border = "none",
  animation_fps = 30,
  max_particles = 180,
  particle_multiplier = 1,
  default_effect = { "ripple", "sparkle", "orbit", "sakura", "confetti" },

  render = {
    radius = 6,
    avoid_completion_menu = true,
    transparent = true, -- 默认开启；false 可恢复不透明浮窗
    show_text = true, -- 固定位置默认 true；光标模式默认 false
    combo_position = "center", -- 光标模式默认 top；none 表示隐藏
    safe_radius = { x = 1, y = 0 }, -- 仅用于光标模式
    offset = { x = 2, y = 1 }, -- 仅用于光标模式
  },

  show_on_insert = true,
  show_on_delete = true,
  enable_combo = true,
  combo_threshold = 1,
  combo_timeout = 400,
  heat_map = {
    [10] = "rainbow",
    [20] = "fire",
  },
  enable_shake = true,
  shake_intensity = 1,

  triggers = {
    ["{"] = "explode",
    ["["] = "matrix",
    ["?"] = "sparkle",
    ["+"] = "fire",
    ["<"] = "heart",
  },

  enable_sound = false,
  sound_pack = "default", -- default 或 none
  sound_volume = 1,
  sound_on_insert = true,
  sound_on_delete = true,
  sound_file_insert = nil, -- 字符串或路径列表
  sound_file_delete = nil,

  ignore_paste = true,
  disable_on_macro = true,
  excluded_filetypes = { "TelescopePrompt", "NvimTree", "neo-tree", "lazy", "mason", "dashboard" },
  excluded_buftypes = { "nofile", "terminal", "prompt" },
  winblend = 0, -- 固定位置或 transparent=false 时生效

  integrations = {
    save = { enabled = true, effect = "ripple", intensity = 1 },
    diagnostics_clear = { enabled = true, effect = "firework", intensity = 2 },
    test_success = {
      enabled = true,
      effect = "firework",
      intensity = 3,
      user_events = { "SparksTestSuccess" },
    },
  },
})
```

`position` 是主要位置配置。固定位置默认使用透明浮窗、显示事件文字、居中显示
Combo。设置 `render.transparent = false` 后使用 `winblend` 控制不透明度。
设置 `position = "cursor"` 后会隐藏
重复输入字符、把 Combo 放在顶部，并保护光标行中央的三个单元。`render.offset` 只
作用于光标模式，正数 `x` 向右、正数 `y` 向下。旧的
`render.mode = "cursor" | "corner"` 仍兼容，但新配置建议统一使用 `position`。只有未
显式配置对应 render 字段时才会使用模式默认值；显式配置始终优先。
旧的 `render.mode = "corner"` 保留不透明默认值，其余位置默认透明。

每种效果的配色可以使用任意 Neovim 高亮组：

```lua
require("sparks").setup({
  particle_colors = {
    confetti = { "DiagnosticOk", "DiagnosticInfo", "DiagnosticWarn" },
    fire = { "DiagnosticWarn", "DiagnosticError" },
  },
})
```

## 公共接口

其他插件、映射或 autocmd 可以直接发射反馈：

```lua
local accepted, reason = require("sparks").emit({
  effect = "confetti",
  text = "PASS",
  intensity = 2,
  force = true,
  throttle = false,
})
```

成功时返回 `true`；拒绝时返回 `false`，原因是 `disabled`、`excluded`、
`throttled`、`unknown_effect`、`invalid_event` 或 `invalid_window`。

注册数据驱动特效：

```lua
require("sparks").register_effect("comet", {
  chars = { "*", ".", "+" },
  count = 8,
  life = { 20, 35 },
  gravity = 0.04,
  drag = 0.98,
  velocity = function(context)
    return (math.random() - 0.5) * 1.8, -0.8
  end,
})
```

内置效果包括 `confetti`、`explode`、`fire`、`fizz`、`heart`、`matrix`、
`rain`、`snow` 和 `sparkle`。个性化效果 `yueyue`、`manman`、`nghuhu` 和
`shenyiao` 仍然可用，以保证旧配置和彩蛋兼容。
这四种效果的字符和配色不会被 Combo 热度覆盖，原有 `triggers` 可直接继续使用。

## 进阶配置与个人场景

以下展示新功能的默认值和自定义方式，可合并到已有 `opts`，无需删除原来的私人映射。

```lua
require("sparks").setup({
  position = "right-center", -- 跟随光标仍需显式设置为 cursor
  speed = 1, -- 0.1 到 5，整体动画速度，默认 1
  render = {
    fade = true, -- 颜色渐隐；非真彩色终端保留字符退化方案
    avoid_text = true, -- 透明浮窗中避开正文的非空字符
    avoid_selection = true, -- 透明浮窗中保护可见选区
    prefer_whitespace = true, -- 透明浮窗优先从邻近空白处发射
  },
  performance = {
    adaptive = true,
    frame_budget_ms = 8, -- 整个动画时钟的平均处理预算
    min_quality = 0.25, -- 超预算时减少新发射数量，恢复后渐增
  },
  combo = { smooth = true, cooldown = 1800, meter = true },
  feedback = {
    enabled = true,
    yank = true,
    paste = true,
    search = true,
    undo = true,
    duration = 300,
    max_cells = 2000,
  },
  scenes = {
    my_easter_egg = {
      { effect = "constellation", text = "玥" },
      { delay = 1200, effect = "yueyue", intensity = 2 },
      { delay = 500, effect = "heart" },
    },
  },
  phrases = { ["想你了"] = "my_easter_egg" },
  phrase_cooldown = 3000,
  projects = {
    ["~/work/demo"] = { preset = "streamer", position = "bottom-right" },
  },
  companion = { enabled = true, zodiac = "random", right_padding = 12 },
})
```

`feedback` 四项默认都开启；复制淡出、粘贴扫光、搜索脉冲和撤销脉冲不覆盖用户的按键映射。
粘贴反馈观察普通模式的 `p/P`，撤销反馈观察 undo tree，搜索反馈针对光标落到的单行匹配。
其他插件或自定义粘贴命令可主动调用 `highlight()`：

```lua
require("sparks").highlight({
  start = { 0, 0 }, -- 0 起始行号、字节列
  finish = { 0, 12 }, -- 结束字节列不包含在范围内
  style = "pulse", -- fade、pulse 或 sweep
})
```

场景按顺序播放，`delay` 是距离前一步的毫秒数；新场景替换旧场景。
内置 `celebrate`、`love`、`focus`，可通过 `:SparksScene celebrate` 播放。
默认输入 `:spark:`、`:love:`、`:zen:` 分别触发这三个场景。配置 `phrases` 会替换默认短语表，
配置为空表 `{}` 则关闭所有短语彩蛋。
短语只观察正常输入，不读取已有文件内容；移动光标、删除或替换会中断短语匹配，粘贴和宏不触发。
切换窗口、禁用或重新 `setup()` 会取消未播放的步骤。
`projects` 在 `setup()` 时按当前工作目录选择最长匹配路径，项目配置优先；切换工作目录后需重新调用 `setup()`。

`require("sparks").status()` 返回 Combo、热度、粒子数量、帧耗时、质量和活动任务数，
可供 lualine 等状态栏读取。`combo.meter` 打开小能量条；里程碑烟花有冷却期。
设置 `vim.g.sparks_enabled = false` 或 `vim.b.sparks_enabled = false` 可全局或按 buffer 暂停反馈，
`force = true` 也不会绕过这两个开关。`:SparksToggle` 会立即关闭全部动画。

## 展示模式与小精灵

- `:SparksShowcase stars`：可见代码的星河散动。
- `:SparksShowcase sand`：字符像沙粒落下。
- `:SparksShowcase assemble`：字符散开后重新聚合。
- `:SparksCompanion`：切换右下角小精灵，仅在插入模式输入时播放动作，普通模式静止。

展示模式只绘制可见内容的临时副本，最多 1200 个字符，不改原文件、寄存器和撤销历史。
4 秒后自动结束，也可用 `q`、`Esc` 或 `Enter` 退出。小精灵默认开启，会保留一个低工作量的时钟任务。

小精灵有 12 套纯 ASCII 生肖造型，每套都有静止、输入活跃和成功表情；成功跳跃也只在正在输入时播放。
每个生肖使用独立的约 9～10 行紧凑轮廓，马是没有装备的普通马，蛇是单眼侧视的扁长尖头与盘绕蛇身，
龙采用腾空的中国长龙，可查看[完整 ASCII 图鉴](docs/companions.md)。
十二生肖统一使用 **24 列 × 10 行**画布，兼顾占用空间与辨识度，比原来的 42×12 减少约 52% 的面积。
较大的动物已实际重绘缩小，龙改为紧凑盘曲的腾空造型。较小的造型用空白补齐，靠右、靠下对齐。
切换生肖也不会改变浮窗尺寸，绘制仍然只有 ASCII 笔画。
生肖画布默认距离当前编辑窗口右边缘 **12 个英文字符宽（12 列）**，由 `right_padding` 配置。
它会寻找空白位置以保护正文和选区；窄窗口空间不足时缩小留白，避免越界。

| 生肖 | 专属循环动作 | 生肖 | 专属循环动作 |
| --- | --- | --- | --- |
| 鼠 | 细长尾巴摆动 | 马 | 踏步、抬蹄和鬃毛摆动 |
| 牛 | 下颌咀嚼、草叶缩短 | 羊 | 抖动胡须 |
| 虎 | 带环纹的长尾甩动 | 猴 | 抬手到耳朵上方挠头 |
| 兔 | 折耳、动鼻子 | 鸡 | 低头啄食 |
| 龙 | 云上腾空、身尾起伏、龙须摆动 | 狗 | 张嘴吠叫、声波扩散 |
| 蛇 | 固定朝左、水平吐信，眼睛不眨动 | 猪 | 鼻孔收缩、喷出鼻息 |

动作使用四相位循环，只有插入/替换模式输入时播放；停止输入约 0.9 秒或退出插入模式后回到静止帧。
仅进入插入模式、普通模式操作或测试成功事件都不会单独启动小精灵动画。用 `companion.enabled = false`
完全隐藏小精灵，不影响其它特效。全部生肖与动作都保持在固定的 24×10 画布内，
尾巴、耳朵等部位运动时不会引起浮窗尺寸和停靠位置抖动。

```lua
companion = { enabled = true, zodiac = "random", right_padding = 12 } -- 默认：每次启动随机选择
-- companion = { enabled = true, zodiac = "year" } -- 按本地当前公历年份
-- companion = { enabled = true, zodiac = "dragon" } -- 固定为龙，也可以写 "龙"
```

| 生肖 | 配置值 | 生肖 | 配置值 |
| --- | --- | --- | --- |
| 鼠 | `rat` / `鼠` | 马 | `horse` / `马` |
| 牛 | `ox` / `牛` | 羊 | `goat` / `羊` |
| 虎 | `tiger` / `虎` | 猴 | `monkey` / `猴` |
| 兔 | `rabbit` / `兔` | 鸡 | `rooster` / `鸡` |
| 龙 | `dragon` / `龙` | 狗 | `dog` / `狗` |
| 蛇 | `snake` / `蛇` | 猪 | `pig` / `猪` |

随机模式在同一个 Neovim 进程内保持不变，重设配置、切换窗口和开关小精灵都不会重新抽取。
插件在 `stdpath("state")/sparks/companion-zodiac` 只保存上次抽到的名称，尽量避免连续两次启动重复；
状态目录不可写时仍可正常随机选择。`year` 使用本地公历年份，元旦切换，而非农历春节：
例如 2026 为马、2027 为羊。`require("sparks").status().companion` 可查看当前生肖。
也可以不重启直接体验：`:SparksCompanion dragon`、`:SparksCompanion 龙`、
`:SparksCompanion year` 或 `:SparksCompanion random`；不带参数时仍是开关。

## 按需关闭

不需要某项功能时可显式关闭，例如：

```lua
opts = {
  feedback = { enabled = false }, -- 或只关闭 yank/paste/search/undo 中的一项
  phrases = {},
  companion = { enabled = false },
  combo = { meter = false },
  integrations = {
    save = { enabled = false },
    diagnostics_clear = { enabled = false },
    test_success = { enabled = false },
  },
  -- 你原有的 triggers 继续保留在这里
}
```

## 编辑器集成

保存和 diagnostics 清零集成由 Neovim autocmd 驱动。不同测试工具的接口并不统一，
因此测试成功集成使用 `User` 事件：

```lua
vim.api.nvim_exec_autocmds("User", { pattern = "SparksTestSuccess" })
```

测试运行器可以在成功后触发该事件，也可以直接调用 `require("sparks").emit()`，
以便自定义文字、效果和强度。

## 命令

- `:SparksToggle`：启用或禁用全部反馈；禁用时立即关闭浮窗。
- `:SparksTest`：依次播放所有已注册特效。
- `:SparksPreview`：打开效果画廊并复制配置。
- `:SparksScene {name}`：播放内置或自定义场景。
- `:SparksShowcase [stars|sand|assemble]`：独立只读展示。
- `:SparksCompanion`：切换待机小精灵。
- `:checkhealth sparks`：检查版本、声音驱动、着色能力和渲染预算。

完整帮助见 `:help sparks`。

## 性能

所有动画共享一个时钟，没有活动任务时自动停止。物理更新与显示帧率分离，旧自定义效果的
`life` 和 `update` 仍以 30 Hz 为基准。粒子数量受 `max_particles` 限制；慢帧时优先减少新粒子，
同一时刻最多排队一个帧回调。光标颜色与正文几何会缓存，颜色渐隐使用有限等级高亮。
透明主题的渐隐使用 `Normal` 背景色，未定义时使用明暗主题的后备色。
运行基准：

```sh
make benchmark
```

基准分别报告事件提交时间与逐帧处理的 p50/p95/max，后者包含更新、网格、正文避让与
Neovim 绘制提交，不包含终端实际呈现延迟。CI 可以设置 `SPARKS_BENCH_MAX_MS`（事件处理）
和 `SPARKS_FRAME_MAX_MS`（帧耗时 p95）作为机器相关阈值。测试方法和基准结果
记录在 [BENCHMARKS.md](BENCHMARKS.md)。

## 开发

```sh
make test
make lint
make benchmark
make demo
```

欢迎贡献新的 preset 和 effect，详见 [CONTRIBUTING.md](CONTRIBUTING.md) 和
[CHANGELOG.md](CHANGELOG.md)。

## 许可证

MIT
