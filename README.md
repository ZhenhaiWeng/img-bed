# img-bed

个人图床仓库：所有图片以 Git 版本化保存，通过 jsDelivr / 镜像线路转成外链 URL。

- 仓库：`https://github.com/ZhenhaiWeng/img-bed`
- 目录规范：`images/<年>/<月>/<日期>-<内容哈希8位>.<扩展名>`
  - 例：`images/2026/12/20261231-3f9a2c1b.png`
  - 命名带内容哈希：同一张图重复上传不会产生重复文件，也不会互相覆盖

## URL 规则

拿到仓库内路径 `images/2026/12/20261231-3f9a2c1b.png` 后，可用以下任一地址访问：

| 线路 | URL 模板 | 实测 |
|---|---|---|
| jsDelivr Gcore（**主**） | `https://gcore.jsdelivr.net/gh/ZhenhaiWeng/img-bed@main/images/...` | 200 直接出图，图片正常 |
| jsDelivr cdn（备用） | `https://cdn.jsdelivr.net/gh/ZhenhaiWeng/img-bed@main/images/...` | 目前对本仓库 301 → raw.githubusercontent.com，国内会失败 |
| jsDelivr Fastly（备用） | `https://fastly.jsdelivr.net/gh/ZhenhaiWeng/img-bed@main/images/...` | 同上，301 → raw |
| ghproxy 镜像 | `https://ghproxy.net/https://raw.githubusercontent.com/ZhenhaiWeng/img-bed/main/images/...` | 200 直接出图，第三方转发，仅应急 |
| GitHub 直链 | `https://github.com/ZhenhaiWeng/img-bed/raw/main/images/...` | 会 302 到 raw.githubusercontent.com，国内打不开，需代理 |

> 实测时间 2026-12-31（出口为代理，非国内家宽）。`raw.githubusercontent.com` 在国内被污染/阻断，
> 而 jsDelivr 主域对未进入自身缓存的文件会 301 回 raw，所以**默认用 gcore 域名**，并保留 ghproxy 兜底。

## 上传图片

```bash
# Git Bash 里执行，可一次传多张（支持 png jpg jpeg gif webp svg avif bmp ico）
bash tools/upload.sh 图片1.png 图片2.jpg

# 可选：指定子目录前缀
bash tools/upload.sh -d blog 封面.webp      # → images/YYYY/MM/blog/xxx.webp
```

或在 PowerShell 里：

```powershell
.\tools\upload.ps1 .\a.png .\b.jpg
```

脚本会自动：哈希重命名 → 复制到 `images/年/月/` → `git commit` → `git push` → 打印 5 条可直接使用的 URL。

也可以直接在 GitHub 网页把图片拖进 `images/` 对应目录，效果一样。

### 用 PicGo / PicList 客户端上传（可选）

在 GitHub 图床里填：

- 仓库名：`ZhenhaiWeng/img-bed`
- 分支：`main`
- Token：GitHub → Settings → Developer settings → Personal access tokens，勾 `repo` 权限
- 自定义域名：`https://cdn.jsdelivr.net/gh/ZhenhaiWeng/img-bed@main`
- 存储路径（可选）：`images/`（PicGo 默认按日期再分层）

## 缓存与更新

- `@main` 地址会被 jsDelivr 缓存（最长约 12 小时）。新图片是新文件名，不受影响；**覆盖同名文件后**想立刻生效，用 commit 哈希或加 `?v=` 版本参数，或访问
  `https://purge.jsdelivr.net/gh/ZhenhaiWeng/img-bed@main/images/...` 手动刷新。
- 图片删除后，CDN 上的缓存仍可能存活一段时间，属正常现象。

## 限制

- GitHub 单文件 ≤ 100MB，但建议压缩到 200KB 以内（网页截图用 PNG，照片用 WebP/JPEG）。
- 仓库体积建议 < 1GB，单个文件建议 < 20MB（jsDelivr 对单文件限制 20MB）。
- 公开仓库：所有人都能读取你的图片，敏感内容请勿上传。

## 国内访问更稳的方案（备选）

| 方案 | 免费额度 | 需要什么 | 国内速度 |
|---|---|---|---|
| GitHub + jsDelivr（当前） | 约 1GB 仓库 + 不限流量 | 仅 GitHub 账号 | 一般，节点在境外，偶有抖动 |
| 腾讯云 COS | 新用户有免费额度，超出后约 ¥0.1/GB/月 + 流量 ¥0.5/GB | 微信/支付宝，需实名 | 快且稳 |
| 阿里云 OSS | 类似 COS | 支付宝，需实名 | 快且稳 |
| Cloudflare R2 | 10GB 存储 + 流量免费 | 需绑定外币卡/PayPal，自定义域名 | 中等（Cloudflare 节点） |
| 七牛云 Kodo | 10GB 存储 + 10GB/月 流量 | 已备案域名 + 实名 | 很快（需备案） |

结论：个人博客/笔记类用 GitHub + jsDelivr 足够；要嵌进面向国内用户的产品页面，建议加一层 COS 或 R2 做镜像，上传脚本可以同时推到两处。
