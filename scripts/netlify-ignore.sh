#!/usr/bin/env bash
# Netlify ignore command for rank-and-rent sites that share this repo.
# Exit 0 = skip the build. Exit 1 = run the build.
# Fail safe: any uncertainty exits 1 so a real change is never skipped.

set -u

build() {
  echo "BUILD: $*"
  exit 1
}

skip() {
  echo "SKIP: $*"
  exit 0
}

folder_for_site() {
  case "$1" in
    peoria-deck-pros) echo "deck" ;;
    rr-peoria-junk-removal) echo "junk" ;;
    rr-peoria-epoxy-flooring) echo "epoxy" ;;
    rr-peoria-spray-foam) echo "spray" ;;
    pure-water-peoria) echo "peoria-water-filtration" ;;
    rr-treeremovallancaster) echo "lancaster-tree" ;;
    rr-powerwashinglancaster) echo "lancaster-power" ;;
    rr-gutterinstallationlancaster) echo "lancaster-gutter" ;;
    garage-fix-lancaster) echo "garage" ;;
    lancaster-float-co) echo "float" ;;
    american-landtrust-template) echo "american-landtrust-template" ;;
    *) echo "" ;;
  esac
}

folder_for_site_id() {
  case "$1" in
    93a2ad32-085d-448b-8410-af19a34c2e0d) echo "deck" ;;
    062fd7b5-2968-49fd-a39e-17ce4c28523e) echo "junk" ;;
    2db916d3-358c-4cd4-b108-4a2a3772181c) echo "epoxy" ;;
    9831ea67-f55b-43cc-ae27-beb3c9b21ada) echo "spray" ;;
    6a34ec8d-079f-479b-8c4a-d34bc9203b06) echo "peoria-water-filtration" ;;
    d759ea97-bd6a-438f-9e36-0266fbfc7b5c) echo "lancaster-tree" ;;
    7738e3a8-3499-4e77-8f4e-36b05cc55c31) echo "lancaster-power" ;;
    5fd6d200-478d-47f9-a78d-f247513c9e0d) echo "lancaster-gutter" ;;
    b37d5386-58c2-47d2-910f-877a793ad4d9) echo "garage" ;;
    b5a3bbb3-3ed4-4c88-aa8f-eccb92bf51a7) echo "float" ;;
    d9c64fe7-01a8-4f0c-a766-3d6d949ee72e) echo "american-landtrust-template" ;;
    *) echo "" ;;
  esac
}

command -v git >/dev/null 2>&1 || build "git is not available"

repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" || build "could not resolve the git repository root"
cd "$repo_root" || build "could not enter the git repository root"

site_name="${SITE_NAME:-}"
site_id="${SITE_ID:-}"
folder="$(folder_for_site "$site_name")"
if [ -z "$folder" ]; then
  folder="$(folder_for_site_id "$site_id")"
fi
[ -n "$folder" ] || build "unknown site SITE_NAME=${site_name:-<empty>} SITE_ID=${site_id:-<empty>}"

commit_ref="${COMMIT_REF:-}"
cached_ref="${CACHED_COMMIT_REF:-}"
[ -n "$commit_ref" ] || build "COMMIT_REF is missing"
[ -n "$cached_ref" ] || build "CACHED_COMMIT_REF is missing"
[ "$cached_ref" != "$commit_ref" ] || build "CACHED_COMMIT_REF equals COMMIT_REF (no usable build cache)"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || build "not inside a git work tree"

git cat-file -e "${cached_ref}^{commit}" 2>/dev/null || build "CACHED_COMMIT_REF ${cached_ref} is not present in the clone"
git cat-file -e "${commit_ref}^{commit}" 2>/dev/null || build "COMMIT_REF ${commit_ref} is not present in the clone"

# Shared skip logic and root headers. A change here is treated as a site change
# for every mapped site so header or ignore-script updates cannot be skipped.
git diff --quiet "$cached_ref" "$commit_ref" -- netlify.toml scripts/netlify-ignore.sh
shared_status=$?
if [ "$shared_status" -eq 1 ]; then
  build "root netlify.toml or scripts/netlify-ignore.sh changed"
elif [ "$shared_status" -ne 0 ]; then
  build "git diff for shared config failed with status ${shared_status}"
fi

git cat-file -e "${commit_ref}:${folder}" 2>/dev/null || build "site folder ${folder} is missing at COMMIT_REF"

git diff --quiet "$cached_ref" "$commit_ref" -- "$folder"
folder_status=$?
if [ "$folder_status" -eq 0 ]; then
  skip "${site_name:-$site_id} folder ${folder} unchanged between ${cached_ref} and ${commit_ref}"
elif [ "$folder_status" -eq 1 ]; then
  build "${site_name:-$site_id} folder ${folder} changed between ${cached_ref} and ${commit_ref}"
else
  build "git diff for ${folder} failed with status ${folder_status}"
fi
