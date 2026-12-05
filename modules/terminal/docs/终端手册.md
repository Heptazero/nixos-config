# 终端手册

> 记不住就打开这个：按 **`Win+Shift+M`** 随时弹出（再按一次关掉）。
> 下面所有命令都可以直接复制粘贴。

---

## 一、最常用

| 想干嘛 | 怎么按 |
|---|---|
| 开终端 | `Win+T` |
| 打开启动器 | `Win+D` |
| 看所有快捷键 | `Win+Shift+/` |
| 打开这份手册 | `Win+Shift+M` |
| 锁屏 | `Win+Alt+L` |
| 退出 niri | `Win+Shift+E` |

`Win` 就是键盘左下角的 Windows 徽标键。

---

## 二、niri 窗口操作

| 按键 | 作用 |
|---|---|
| `Win+Q` | 关闭当前窗口 |
| `Win+H/J/K/L` 或方向键 | 左右上下切换焦点 |
| `Win+Ctrl+H/J/K/L` | 移动窗口 |
| `Win+U` / `Win+I` | 上一个 / 下一个工作区 |
| `Win+Ctrl+U` / `Win+Ctrl+I` | 把窗口移到上 / 下工作区 |
| `Win+Shift+H/J/K/L` | 焦点切到别的显示器 |
| `Win+V` | 窗口在"平铺 / 浮动"之间切换 |
| `Win+F` | 当前列最大化 |
| `Win+Shift+F` | 全屏 |
| `Win+O` | 总览（所有窗口缩略图） |
| `Win+W` | 当前列变标签页 |
| `Win+Minus` / `Win+Equal` | 调窗口宽度 |
| `Win+Shift+P` | 关显示器（省电） |

---

## 三、顶栏点击

顶栏每一项都可以点，弹出一个小浮窗，**再点一次就关掉**：

| 点哪里 | 弹出什么 |
|---|---|
| `CPU` / `RAM` | `btop`（看进程、CPU、内存） |
| `WIFI` / `LAN` | `nmtui`（连 WiFi） |
| `BT` | `bluetoothctl`（连蓝牙） |
| `VOL` | `pavucontrol`（音量 / 输出设备） |
| 时间 | 日历 |

---

## 四、连蓝牙

**点顶栏 `BT`**，在弹出的终端里依次输入：

```
scan on
```

等出现你的设备（形如 `[NEW] Device 4C:xx:xx:xx:xx:xx 耳机名`），然后：

```
pair 4C:xx:xx:xx:xx:xx
trust 4C:xx:xx:xx:xx:xx
connect 4C:xx:xx:xx:xx:xx
```

弹 `yes/no` 就输 `yes`。连上后声音在 `pavucontrol`（点 `VOL`）里切到耳机。

**右键点 `BT`** = 直接开关蓝牙。

---

## 五、上网（连 WiFi）

**点顶栏 `WIFI`**，在弹出的 `nmtui` 里：

1. 选 `Activate a connection`
2. 选你的 WiFi，回车
3. 输密码

---

## 六、截图

| 按键 | 作用 |
|---|---|
| `Print` | 框选区域截图 |
| `Ctrl+Print` | 整屏截图 |
| `Alt+Print` | 当前窗口截图 |

截图存在 `~/Pictures/Screenshots/`。

---

## 七、给手机/Windows 传文件

打开 **LocalSend**（`Win+D` 输 `localsend`），手机上也装一个，同一 WiFi 下就能互传。

---

## 八、NixOS 系统维护

| 想干嘛 | 命令 |
|---|---|
| 改配置 | `sudo nvim /etc/nixos/configuration.nix` |
| 让改动生效 | `sudo nixos-rebuild switch` |
| 回滚到上一版 | `sudo nixos-rebuild switch --rollback` |
| 看所有版本 | `nixos-rebuild list-generations` |
| 清理旧版本（省空间） | `sudo nix-collect-garbage -d` |
| 看磁盘占用 | `df -h /` |

> 注意：**所有安装/卸载软件都是"改配置 → rebuild"**，不要手动删 `/nix/store` 里的东西。

---

## 九、会话看板

看每个 AI 会话在改什么：浏览器打开

```
http://127.0.0.1:8099
```

共享记录文件：

```
cat ~/.local/share/session-board/notes.md
```

---

## 十、文件都在哪

| 东西 | 路径 |
|---|---|
| 系统总配置 | `/etc/nixos/configuration.nix` |
| 附加模块（Edge/翻译） | `/etc/nixos/nixos-translate.nix` |
| niri 配置 | `~/.config/niri/config.kdl` |
| 顶栏配置 | `~/.config/waybar/config.jsonc` |
| 顶栏样式 | `~/.config/waybar/style.css` |
| 我写的安装脚本 | `~/d` |
| 会话看板程序 | `~/.local/bin/session-board.js` |
| 弹窗脚本 | `~/.local/bin/pop` |
| 截图脚本 | `~/.local/bin/screenshot` |

---

## 十一、出问题了怎么办

1. **画面卡死 / 黑屏**：按 `Ctrl+Alt+F3` 切到文字终端，登录后敲：
   ```
   sudo nixos-rebuild switch --rollback
   sudo reboot
   ```
2. **niri 起不来**：登录界面（`Ctrl+Alt+F1`）右下角齿轮选 **GNOME** 先进桌面
3. **顶栏不见了**：终端里敲
   ```
   waybar &
   ```
4. **改坏了配置**：先备份再改
   ```
   sudo cp /etc/nixos/configuration.nix /etc/nixos/configuration.nix.bak
   ```

---

## 内存与 CPU

**看总量和剩余**：

```
free -h
```

**看谁在吃 CPU / 内存（按占用排序）**：

```
ps aux --sort=-%cpu | head -10
ps aux --sort=-%mem | head -10
```

**交互式看（推荐 htop）**：

```
htop
```

`htop` 里：`F6` 排序、`F9` 杀进程、`q` 退出。

**看内核/负载**：

```
uptime
```

三个数字分别是 1、5、15 分钟的平均负载，超过 CPU 核数就说明在排队。

---

## 音量与声音

**看当前音量**：

```
wpctl status
```

**调音量**：

```
wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+
wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
wpctl set-mute   @DEFAULT_AUDIO_SINK@ toggle
```

**切换输出设备**（耳机 / 外接）：先 `wpctl status` 找到设备编号，再

```
wpctl set-default <编号>
```

**图形界面**（只在你想要时用）：

```
pavucontrol
```

