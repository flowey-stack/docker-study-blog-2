#!/usr/bin/env bash
# 啟動映像檔，確認首頁和每一篇文章都打得開
set -euo pipefail
image="$1"
id=$(docker run -d -p 127.0.0.1::80 "$image")
trap 'docker rm -f "$id" >/dev/null' EXIT
base="http://$(docker port "$id" 80/tcp | head -n 1)"
curl -fsS --retry 15 --retry-delay 1 --retry-all-errors -o /dev/null "$base/"
echo "OK /"
root=/usr/share/nginx/html
count=0
while IFS= read -r file; do
  page="${file#"$root"/}"
  page="${page%.html}"
  url=$(jq -rn --arg p "$page" '$p | split("/") | map(@uri) | join("/")')
  curl -fsS -o /dev/null "$base/$url"
  echo "OK /$page"
  count=$((count + 1))
done < <(docker exec "$id" find "$root" -name '*.html')
test "$count" -ge 2
code=$(curl -s -o /dev/null -w '%{http_code}' "$base/no-such-page")
test "$code" = 404
echo "全部通過，共檢查 $count 頁"
