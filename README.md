# sparks.nvim

[![CI](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml)
[![Neovim](https://img.shields.io/badge/Neovim-0.10%2B-57A143?logo=neovim)](https://neovim.io/)
[![License](https://img.shields.io/github/license/wsgggws/sparks.nvim)](LICENSE)

基于物理粒子的 Neovim 输入反馈插件。动画可以固定在右侧或跟随真实光标，继承当前
语法颜色，支持 Combo、编辑器事件反馈和用户自定义特效，同时不会阻塞输入。

输入时播放粒子动画，退出插入／替换模式后立即关闭输入粒子。普通模式由右侧半身孙悟空响应常用移动与搜索。
正文与选区避让默认开启，
默认位置为右中，声音默认关闭。手动预览和公共接口仍可主动播放动画。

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
- 交互效果画廊、手动场景、项目配置与只读展示动画。
- 普通模式孙悟空攀树、筋斗云和火眼金睛，默认每 30 分钟提醒休息。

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

## 动画增强与手动场景

以下配置可合并到已有 `opts`，保留原来的私人 `triggers`：

```lua
require("sparks").setup({
  position = "right-center", -- 跟随光标设置为 cursor
  speed = 1,
  render = {
    transparent = true,
    fade = true,
    avoid_text = true,
    avoid_selection = true,
    prefer_whitespace = true,
  },
  performance = { adaptive = true, frame_budget_ms = 8, min_quality = 0.25 },
  combo = { smooth = true, cooldown = 1800 },
  scenes = {
    personal = {
      { effect = "constellation", text = "玥" },
      { delay = 1200, effect = "yueyue", intensity = 2 },
    },
  },
  projects = { ["~/work/demo"] = { preset = "streamer" } },
})
```

正文、选区避让与邻近空白发射默认开启，减少动画遮挡输入内容。颜色渐隐、平滑热度、里程碑烟花、
震动、自适应粒子预算和按时间更新的物理效果继续保留；`combo.cooldown` 控制里程碑烟花间隔。

场景通过 `:SparksScene personal` 或 `require("sparks").play("personal")` 手动播放。
内置 `celebrate`、`love`、`focus`；`delay` 是距离前一步的毫秒数，新场景替换旧场景。
切换窗口、禁用或重新 `setup()` 会取消未播放的步骤。
`projects` 在 `setup()` 时选择当前目录的最长匹配路径，切换目录后需重新调用 `setup()`。

`require("sparks").status()` 返回 Combo、热度、粒子数量、帧耗时、质量和活动任务数，可供状态栏读取。
设置 `vim.g.sparks_enabled = false` 或 `vim.b.sparks_enabled = false` 可全局或按 buffer 暂停动画；
`force = true` 也不会绕过这两个开关。`:SparksToggle` 会立即关闭全部动画。

## 普通模式：孙悟空爬树

当前编辑窗口的右边缘是一棵看不见的树，悟空朝左露出半身，默认最多 7 列 × 6 行。
角色整体距离编辑区顶部、底部各至少 3 行；窗口不足 12 行时隐藏。
静止时不循环动作，进入插入／替换模式约 100 毫秒内缩回，退出后重新探出；原有输入特效和私人映射继续使用。

![孙悟空移动、搜索与休息提醒实录](assets/wukong.gif)

| 操作 | 动作 |
| --- | --- |
| `h/k`、左／上方向键 | 小步上攀 |
| `j/l`、右／下方向键 | 小步下滑 |
| `gj/gk` | 下滑／上攀，兼容 LazyVim 默认映射 |
| `w/e/W/E`；`b/B/ge/gE` | 分别向下／向上加速 |
| `0/^/$` | 金箍棒借力：行首／首个非空字符向上，行尾向下 |
| `5j`、`10k`、`2w` 等带数字的移动 | 按次数加速攀爬，不使用金箍棒 |
| `dd`、`2dd` | 举棒斜劈地面，展开三角形棒影与尘土，再收棒 |
| `yy` | 手中转棒一圈，再横抱胸前 |
| `3yy`、`5yy` 等带次数的整行复制 | 连续转棒后横抱收势；最多演示 5 圈，复制行数仍按原命令执行 |
| `u` | 撤销成功后反向舞棒，树高不变 |
| 当前文件保存成功 | 金箍棒缩成绣花针、放回耳朵，再拍拍手 |
| `gg/G` | 筋斗云到顶／到底；带行号时按文件比例落位 |
| `/ ?` 及搜索词输入期间 | 手掌搭在眉上、弯肘连肩，眼睛朝左眺望；输入和退格时保持静止 |
| `/ ?` 确认后、`n/N/*/#` | 成功移动到结果后亮起火眼金睛 |

单步至少移动一个可见行；文件光标触边仍可控制独立树高，`gg/G` 始终能到树的两端。
兼容用户 Lua／`<Cmd>` 映射中同步执行的移动；取消或搜索失败后回到静止抓树姿态。
眼光仅向左展开，腾云结束有抓顶／落地收势；展开技能时身体不会左右跳位。
金箍棒动作默认开启，设 `skills.staff = false` 可关闭；普通数字移动只攀爬，`gg/G` 仍用筋斗云。
金箍棒动作统一从约 45° 斜持棒起手；转棒与反转方向相反，`yy` 最后仍横抱胸前。
`0/^/$` 还受 `skills.word` 控制；舞棒最多 11×6，保持朝左与上下留白。
搜索眺望同样使用 11×6，为手掌和弯曲的手臂留出空间，身体锚点保持固定。
保存动作只响应当前文件的成功写入，插入模式保存、后台文件保存和写入失败不播放，也不延后补播。
转棒每圈约 320 毫秒，横抱停留约 260 毫秒；新动作可打断，进入插入模式即收起，宏不表演。
次数前缀合并，不堆积播放。Ctrl 组合键、折叠、标记、其它复制或跳转插件仍无专属动画。
角色避开正文、选区和浮窗；只在活动编辑窗口显示，各窗口保留独立树高。
输入 `yi'`、`yi"`、`di'`、`ci'` 等文本对象时，悟空在操作符等待期间暂停绘制，操作结束后恢复，避免干扰复制、删除和修改。
动画复用固定的空白画布，更新帧不反复改写浮窗文本，兼容通过 `getchar()` 等待字符的映射。

```lua
wukong = {
  enabled = true, -- false：关闭悟空及其提醒，不影响输入粒子
  intensity = "balanced", -- subtle / balanced / streamer
  reduced_motion = false,
  skills = { climb = true, word = true, cloud = true, eyes = true, staff = true },
  rest = {
    enabled = true, -- false：关闭休息提醒，保留悟空移动动画
    interval = 30, -- 分钟
    duration = 2400, -- 动画毫秒数
    snooze = 5, -- 稍后提醒的分钟数
    language = "zh", -- zh / en
    ascii_text = false, -- true：使用纯 ASCII 英文提醒
  },
}
```

休息计时包括普通模式阅读和插入模式编辑，收到焦点事件后按聚焦时间累计；没有焦点事件的终端使用会话时间。
失焦暂停，长时间休眠不补算。到点后等待普通模式空隙，不打断输入、搜索、宏或未完成的命令。
提醒为透明云气与短文案，约 2.4 秒后静态文字最多停留 6 秒；任意按键结束提醒，原操作照常执行。

- `:SparksWukong [on|off|toggle]`：独立开关；`status` 查看动作、树高、可见状态与计时口径。
- `:SparksRest now`：体验提醒；`snooze` 稍后提醒；`dismiss` 关闭本次；`mute/resume` 本会话静音／恢复。
- `require("sparks").status().wukong`：查看动作、树高、提醒进度与计时口径。

详细规则见保留并更新的[设计文档](docs/wukong-normal-mode-design.md)。

## 展示模式

- `:SparksShowcase stars`：可见代码的星河散动。
- `:SparksShowcase sand`：字符像沙粒落下。
- `:SparksShowcase assemble`：字符散开后重新聚合。

展示模式只绘制可见内容的临时副本，最多 1200 个字符，不改原文件、寄存器和撤销历史。
4 秒后自动结束，也可用 `q`、`Esc` 或 `Enter` 退出。没有活动动画时，时钟自动停止。

## 编辑器集成

保存、diagnostics 清零和测试成功集成继续保留，但只在插入／替换模式显示粒子动画，普通模式不自动播放。
保存和 diagnostics 清零由 Neovim autocmd 驱动。不同测试工具的接口并不统一，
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
- `:checkhealth sparks`：检查版本、声音驱动、着色能力和渲染预算。

完整帮助见 `:help sparks`。

## 性能

所有动画共享一个时钟，没有活动任务时自动停止。物理更新与显示帧率分离，旧自定义效果的
`life` 和 `update` 仍以 30 Hz 为基准。粒子数量受 `max_particles` 限制；慢帧时优先减少新粒子，
同一时刻最多排队一个帧回调。光标颜色与正文几何会缓存，颜色渐隐使用有限等级高亮。
透明主题的渐隐使用 `Normal` 背景色，未定义时使用明暗主题的后备色。
悟空静止时不刷新动画帧；启用休息提醒时，另有一个每秒检查一次的计时器，关闭悟空会一并清理。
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
