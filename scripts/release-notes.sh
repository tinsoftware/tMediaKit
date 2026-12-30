#!/usr/bin/env bash
# Ghi chú phát hành "Có gì mới" từ tiêu đề commit kể từ thẻ v* trước → stdout (markdown).
# CI (bước GitHub Release) ghi vào Release của kho mã nguồn + tMediaKit-releases và tMediaKit-update.json;
# app hiện trong khung "Có bản mới" (tmk_dialogs.UpdateDialog). Cần checkout fetch-depth: 0.
# Commit chỉ sửa bản web (web/) không vào ghi chú bản máy tính.
# Mốc so sánh: bản cuối đã có trên tMediaKit-releases (tham số 2, CI truyền) – lần phát hành hỏng giữa chừng thì
# thay đổi của nó vẫn gộp vào lần sau; không có / không tìm thấy thẻ đó → thẻ v* gần nhất.
# Viết tay: tạo docs/release-notes/v0.4.6.md (## Có gì mới…, Mới / Nhanh hơn / Sửa lỗi, phần English) trước khi phát hành.
# Dùng: scripts/release-notes.sh <thẻ mới, VD v1.0.13> [thẻ của bản phát hành trước]
set -euo pipefail
tag="${1:?thẻ mới}"
prev="${2:-}"
if [ -z "$prev" ] || ! git rev-parse -q --verify "refs/tags/$prev" >/dev/null || [ "$prev" = "$tag" ]; then
  prev="$(git describe --tags --abbrev=0 --match 'v*' HEAD 2>/dev/null || true)"
  [ "$prev" = "$tag" ] && prev="$(git describe --tags --abbrev=0 --match 'v*' HEAD^ 2>/dev/null || true)"
fi
range="${prev:+$prev..}HEAD"
max=40
# chỉ TÍNH NĂNG / SỬA LỖI (tGKIT mục 11): commit chạm mã app (src/, lang/, tệp dự án) qua bộ lọc chung tKit
# scripts/tkit-notes-filter.sh (chép y nguyên từ tFolderAudit) – bỏ CI, bản dịch, tài nguyên, CLAUDE.md, tên unit / tệp, thông tin cá nhân
mapfile -t lines < <(git log "$range" --no-merges --format='%s' -- src lang '*.lpr' '*.lpi' |
  grep -viE '^(merge|gộp |revert "|wip\b|bump|\[skip ci\])' | bash "$(dirname "$0")/tkit-notes-filter.sh" || true)
# ghi chú viết tay cho người dùng (docs/release-notes/<thẻ>.md) → dùng thay danh sách tiêu đề commit
if [ -f "docs/release-notes/$tag.md" ]; then
  cat "docs/release-notes/$tag.md"
else
echo "## Có gì mới trong tMediaKit $tag"
echo
if [ "${#lines[@]}" -eq 0 ]; then
  echo "- Sửa lỗi nhỏ và cải thiện độ ổn định."
else
  for ((i = 0; i < ${#lines[@]} && i < max; i++)); do echo "- ${lines[$i]}"; done
  [ "${#lines[@]}" -gt "$max" ] && echo "- … và $(( ${#lines[@]} - max )) thay đổi khác."
fi
fi
echo
echo "---"
echo "Bản Windows 64-bit portable: giải nén, chạy tMediaKit.exe; lần đầu app tự tải ffmpeg và các công cụ cần dùng."
exit 0
