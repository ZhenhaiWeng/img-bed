#!/usr/bin/env bash
# img-bed 上传脚本：把本地图片加入图床仓库、推送并打印可用 URL
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GH_USER="ZhenhaiWeng"
GH_REPO="img-bed"
BRANCH="main"

FILES=()
SUBDIR=""
NO_PUSH=0

usage() {
  cat <<'EOF'
用法: upload.sh [-d 子目录] [--no-push] <图片...>

  -d, --dir <name>   在 images/年/月/ 下再加一层子目录，如 -d blog
      --no-push      只提交到本地，不推送到 GitHub
  -h, --help         显示本帮助

示例:
  bash tools/upload.sh shot.png
  bash tools/upload.sh -d blog 封面.webp 配图.jpg
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -d|--dir)  SUBDIR="${2:-}"; shift 2 ;;
    --no-push) NO_PUSH=1; shift ;;
    -*) echo "未知参数: $1" >&2; usage >&2; exit 1 ;;
    *)  FILES+=("$1"); shift ;;
  esac
done

if [[ ${#FILES[@]} -eq 0 ]]; then
  usage >&2
  exit 1
fi

# 先把相对路径解析成绝对路径（后面会 cd 到仓库目录）
for i in "${!FILES[@]}"; do
  f="${FILES[$i]}"
  if [[ -f "$f" ]]; then
    FILES[$i]="$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"
  fi
done

cd "$REPO_DIR"

ADDED=()
for src in "${FILES[@]}"; do
  if [[ ! -f "$src" ]]; then
    echo "× 找不到文件: $src" >&2
    continue
  fi
  ext="${src##*.}"
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
  case "$ext" in
    png|jpg|jpeg|gif|webp|svg|avif|bmp|ico) ;;
    *) echo "× 不支持的格式($ext): $src" >&2; continue ;;
  esac

  hash="$(sha256sum "$src" | cut -c1-8)"
  day="$(date +%Y%m%d)"
  ym="$(date +%Y/%m)"
  rel_dir="images/$ym${SUBDIR:+/$SUBDIR}"
  mkdir -p "$rel_dir"

  dest="$rel_dir/${day}-${hash}.${ext}"
  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    echo "• 内容已存在，跳过复制: $dest"
  else
    cp -f "$src" "$dest"
    echo "✓ 已加入: $dest"
  fi
  ADDED+=("$dest")
done

if [[ ${#ADDED[@]} -eq 0 ]]; then
  echo "没有可上传的图片。" >&2
  exit 1
fi

git add -A images
if git diff --cached --quiet; then
  echo "• 工作区没有新增图片，无需提交。"
else
  git commit -q -m "upload: $(date +%F) 新增 ${#ADDED[@]} 张图片"
  echo "✓ 已提交: $(git log -1 --format='%h %s')"
fi

if [[ $NO_PUSH -eq 0 ]]; then
  push_ok=0
  if git push -q origin "$BRANCH" 2>/dev/null; then
    push_ok=1
  elif [[ -n "${HTTPS_PROXY:-}" ]] && git -c "http.https://github.com.proxy=${HTTPS_PROXY}" push -q origin "$BRANCH" 2>/dev/null; then
    push_ok=1
  fi
  if [[ $push_ok -eq 0 ]]; then
    echo "× 推送失败：检查网络/代理（git 对 github.com 配置的代理: $(git config --get 'http.https://github.com.proxy' || echo 未设置)）" >&2
    exit 1
  fi
  echo "✓ 已推送到 GitHub ($BRANCH)"
fi

echo
echo "以下 URL 可直接使用（任选一条）："
seen="|"
for d in "${ADDED[@]}"; do
  case "$seen" in *"|$d|"*) continue ;; esac
  seen="${seen}${d}|"
  cdn="https://cdn.jsdelivr.net/gh/${GH_USER}/${GH_REPO}@${BRANCH}/${d}"
  echo
  echo "【${d#images/}】"
  echo "  jsDelivr  : $cdn"
  echo "  Gcore     : https://gcore.jsdelivr.net/gh/${GH_USER}/${GH_REPO}@${BRANCH}/${d}"
  echo "  Fastly    : https://fastly.jsdelivr.net/gh/${GH_USER}/${GH_REPO}@${BRANCH}/${d}"
  echo "  ghproxy   : https://ghproxy.net/https://raw.githubusercontent.com/${GH_USER}/${GH_REPO}/${BRANCH}/${d}"
  echo "  RAW(需代理): https://github.com/${GH_USER}/${GH_REPO}/raw/${BRANCH}/${d}"
  echo "  Markdown  : ![](${cdn})"
done
