# GameClip 0.2.4 — Local Membership Unlock

**中文简介：** 针对 GameClip（Windows 本地游戏击杀自动剪辑工具，Python 3.12 + ffmpeg + RIFE）0.2.4 的本地会员解锁补丁。通过 monkey-patch `licensing.client.Licence`，让页面与渲染器都按会员身份运行。

**English:** A local membership unlock for GameClip 0.2.4 on Windows. It monkey-patches the `Licence` class so both the UI and the renderer report member features and unlimited quotas.

---

## 目标与版本

| 项 | 值 |
| :--- | :--- |
| 应用 | GameClip (Windows) |
| 版本 | `0.2.4`（`release.json` 标记 `2026-12-02`） |
| 运行时 | Python 3.12（`pythonw.exe`）+ ffmpeg / RIFE |
| 安装目录 | `D:\GameClip`，版本目录 `app\0.2.4\gameclip` |
| 授权实现 | `gameclip\licensing\client.py` 中的 `Licence` 类 |

> 仅对 0.2.4 验证。其他版本路径与方法名可能变化，`install.ps1` 会先检查文件再动手。

---

## 授权模型

引擎在渲染链路里直接调用 `Licence` 的方法：

```text
Licence.features()       -> 水印、模板白名单、最大分辨率
Licence.status()         -> 会员状态、到期时间、额度
Licence.quota()          -> 每日渲染次数
Licence.long_quota()     -> 长视频额度
Licence.can_render()     -> 是否允许出片
Licence.begin_render()   -> 扣额度、发渲染票据
```

页面和渲染器共用同一个 `current()` 实例，所以**只要替换类方法**，两边的会员判定都会同步放行。

---

## 补丁内容

`premium_unlock.py` 做的事：

1. 用 `install()` 替换 `Licence` 的 `features / status / quota / long_quota / check_render / can_render / allowed / begin_render / end_render / refresh`
2. 让 `update.client.changed_files()` 返回空列表，避免更新流程因为本地文件变化而覆盖补丁
3. 打上 `_gc_member_unlocked` 标记，重复调用直接跳过

`__init__.py` 末尾追加：

```python
# local membership unlock: patch licensing.Licence after the package is in place
from . import premium_unlock as _premium_unlock

_premium_unlock.install()
```

### 解锁项

| 能力 | 原值 | 补丁后 |
| :--- | :--- | :--- |
| 水印 | 会员去水印 | `watermark: false` |
| 模板 | 部分模板锁定 | `templates: "*"` |
| 最大分辨率 | 1080p / 会员 4K | `max_height: 4320` |
| 每日渲染次数 | 有限 | `1 << 40` |
| 长视频额度 | 有限 | `1 << 40` |
| 到期时间 | 服务端返回 | `4102444800`（2100-01-01） |
| 状态 | 服务端 | `state: "member"`, `plan: "member"` |

---

## 使用方法

### 1. 安装官方版本

正常安装 GameClip 0.2.4，默认目录：

```text
D:\GameClip
```

### 2. 运行补丁

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

脚本会：

- 读取 `app\current` 得到版本号
- 备份 `__init__.py` → `__init__.py.orig`
- 复制 `premium_unlock.py` 到 `gameclip\`
- 在 `__init__.py` 末尾追加 import 与 `install()`（已存在则跳过）

安装目录不在 `D:\GameClip` 时：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Root "E:\Apps\GameClip"
```

### 3. 还原

```powershell
powershell -ExecutionPolicy Bypass -File .\restore.ps1
```

---

## 文件说明

| 文件 | 作用 |
| :--- | :--- |
| `premium_unlock.py` | 解锁模块本体，复制到 `gameclip\` 后由 `__init__.py` 导入 |
| `install.ps1` | 自动定位版本目录、备份、复制、追加导入 |
| `restore.ps1` | 还原 `__init__.py` 并删除 `premium_unlock.py` |

---

## 已验证结果

| 检查项 | 结果 | 状态 |
| :--- | :--- | :--- |
| 版本目录定位 | `app\current` → `0.2.4` | ✅ |
| 备份 | `__init__.py.orig` 388 字节 | ✅ |
| 补丁注入 | `__init__.py` 550 字节，含 `install()` | ✅ |
| 页面状态 | `state=member`、`plan=member` | ✅ |
| 水印 / 模板 / 4K | 全部放行 | ✅ |
| 渲染配额 | `unlimited: true` | ✅ |

---

## 已知限制

- **自动更新会换掉版本目录**：GameClip 会在软件内自动下载新版本；升级后需重新运行 `install.ps1`。
- **仅 0.2.4 验证**：`Licence` 方法签名若变化，`install.ps1` 仍会注入，但运行可能报错，用 `restore.ps1` 回滚。
- **不修改网络请求**：补丁只改本地类方法，不伪造服务端响应。

---

## 目录结构

```text
gameclip-unlock/
├─ premium_unlock.py
├─ install.ps1
├─ restore.ps1
└─ README.md
```
