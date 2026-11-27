# 从零发布一个 GitHub 项目（WeekList 实操）

你没发过 GitHub，那就按「先懂 3 个词 → 选一条路 → 照着敲」来。

---

## 一、先搞懂 3 个词，不然会一直晕

| 词 | 大白话 | 类比 |
|---|---|---|
| **仓库 repository** | 一个项目文件夹，GitHub 帮你存在云上，还记着每次改动 | 一个带历史版本的网盘文件夹 |
| **Release** | 给仓库打的「版本包」，可以挂附件（比如 APK） | 软件官网的「下载页」 |
| **raw 直链** | 仓库里某个文件的原始内容地址，能被程序直接读 | 文件的「永久下载地址」 |

你要的「App 能检查更新」，本质就是：**App 去读 raw 直链里的 `latest.json`**。

---

## 二、两条路，选一条

### 路 A：命令行（推荐给你）

因为你机器上 **已经装好 GitHub CLI 了**（`gh` 2.104.0，我刚查过），而且**登录之后我可以直接帮你把仓库建好、代码推上去、Release 发好**——你只需要完成登录这一步。

### 路 B：图形界面（GitHub Desktop）

不想碰命令行就选这个，但要自己点十几下，我没法代劳。

下面先走路 A，路 B 放在文末。

---

## 三、路 A：四步走完

### 第 1 步：登录（这一步只能你来）

打开 Git Bash 或 PowerShell，敲：

```bash
gh auth login
```

然后会问你几个问题，这样选：

```
? What account do you want to log into?        → GitHub.com
? What is your preferred protocol for Git?     → HTTPS
? Authenticate Git with your GitHub credentials? → Yes
? How would you like to authenticate?          → Login with a web browser
```

它会给你一个 **8 位一次性代码**（形如 `A1B2-C3D4`），并提示按回车打开浏览器。

浏览器里：登录 → 粘贴代码 → Authorize。

看到 `✓ Logged in as 你的用户名` 就成了。

> 第一次用会问你要不要装 Git 凭据管理器，选 Yes。

**登录完告诉我一声**，剩下的我来：

1. 建一个叫 `weeklist` 的公开仓库
2. 把整个项目推上去（源码，不含 APK）
3. 建 `v1.2.0` 这个 Release，把 `WeekList-v1.2.0-arm64.apk` 传上去
4. 把 `latest.json` 里的链接换成你真实的用户名
5. 把最终地址给你，你填进 App 就通了

### 第 2 步～第 4 步（如果你想自己来）

```bash
cd C:/Users/21019/WorkBuddy/2026-11-27-12-47-26/weeklist

# 配置提交者身份（换成你的 GitHub 用户名和邮箱）
git config user.name "你的名字"
git config user.email "你的邮箱"

# 初始化并提交
git init
git add .
git commit -m "feat: WeekList v1.2.0"

# 建仓库并推上去（--public 是公开，想私有改 --private）
gh repo create weeklist --public --source=. --push

# 建 Release 并上传 APK（注意 release/ 在 .gitignore 里，所以 APK 走 Release 不走代码）
gh release create v1.2.0 release/WeekList-v1.2.0-arm64.apk \
  --title "v1.2.0 逾期回顾与提醒" \
  --notes "新增逾期任务回顾面板、每晚提醒、周日复盘"

# 确认一下
gh release view v1.2.0
```

---

## 四、`latest.json` 怎么放、地址怎么拿

### 放哪

放在**仓库根目录**（和 README.md 同级）。我已经在项目里建好模板了：`latest.json`。

### 内容（把三处「你的用户名」改掉）

```json
{
  "versionCode": 3,
  "versionName": "1.2.0",
  "notes": "新增逾期回顾、每晚提醒、周日复盘",
  "apkUrl": "https://github.com/你的用户名/weeklist/releases/download/v1.2.0/WeekList-v1.2.0-arm64.apk",
  "pageUrl": "https://github.com/你的用户名/weeklist/releases/latest"
}
```

`versionCode` 是 App 用来比较的整数，**每次发版必须比上一次大**。

### 地址怎么拿 —— 两个选择

| 方式 | 地址格式 | 特点 |
|---|---|---|
| **jsDelivr（推荐）** | `https://cdn.jsdelivr.net/gh/用户名/weeklist@main/latest.json` | 国内访问快、有 CDN 缓存 |
| GitHub raw | `https://raw.githubusercontent.com/用户名/weeklist/main/latest.json` | 官方，但国内经常连不上 |

> 刚推上去 jsDelivr 可能有几分钟缓存延迟，改了文件不生效时在后面加 `?v=2` 强制刷新。

### 最后一步

App 里 →「我的」→「检查更新」→ 把上面那个地址粘进去 → 点「检查」。

以后每次发新版：改 `latest.json` 的 versionCode/versionName、新建一个 Release、传新 APK、更新 apkUrl，就完事了。

---

## 五、发新版的完整清单（存下来照着做）

```bash
# 1. 改版本号，两个地方都要改
#    pubspec.yaml:            version: 1.3.0+4
#    lib/data/services/update_checker.dart:  code = 4

# 2. 打包
cd C:/Users/21019/WorkBuddy/2026-11-27-12-47-26/weeklist
build_apk.bat            # 或者双击

# 3. 提交代码
git add .
git commit -m "feat: v1.3.0 新增 XXX"
git push

# 4. 发 Release 并把 APK 挂上去
gh release create v1.3.0 release/WeekList-v1.3.0-arm64.apk \
  --title "v1.3.0" --notes "这次改了什么"

# 5. 改 latest.json 里的 versionCode / versionName / apkUrl，再 push
git add latest.json && git commit -m "chore: 更新版本信息" && git push
```

---

## 六、几个一定会踩的坑

1. **APK 不要 commit 进仓库**。一个 18MB 的二进制文件每次改动都会让仓库膨胀，而且 GitHub 单文件上限 100MB。所以我在 `.gitignore` 里加了 `/release/`——APK 只挂在 Release 上。
2. **`gh release create` 报 "release already exists"** → 版本号重复了，换一个 tag（比如 `v1.2.1`），或者先 `gh release delete v1.2.0`。
3. **仓库默认分支叫 `main` 还是 `master`** → 新仓库默认 `main`，`latest.json` 的 jsDelivr 地址里要用 `@main`。
4. **国内下 GitHub Release 的 APK 很慢** → 可以用第三方加速前缀，但稳定性不保证。真要长期用，把 APK 传到国内的图床/对象存储更靠谱。
5. **改了 latest.json 但 App 说没更新** → 先看 versionCode 是不是真的比 App 里的大（App 当前是 3）；再看 jsDelivr 缓存，加 `?v=时间戳` 试试。

---

## 七、路 B：GitHub Desktop（图形化）

1. 下载 <https://desktop.github.com>，安装，用 GitHub 账号登录
2. 菜单 `File → Add local repository`，选 `C:\Users\21019\WorkBuddy\2026-11-27-12-47-26\weeklist`
3. 它会提示 "not a git repository"，点 **create a repository** 那行
4. 左下角填 commit message（比如 `feat: WeekList v1.2.0`），点 **Commit to main**
5. 右上角点 **Publish repository**，取消勾选 "Keep this code private" → Publish
6. 打开网页版仓库，点右侧 **Releases → Create a new release**
7. Tag 填 `v1.2.0`，标题填版本名，把 APK 拖到下方的附件区，点 **Publish release**
8. 回到仓库根目录，点 `latest.json` → 铅笔图标编辑 → 把「你的用户名」换成真的 → **Commit changes**

之后同第七节。
