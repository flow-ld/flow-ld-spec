#!/bin/sh
# Builds the specification site into the directory given as argument:
#   latest/index.html   SPEC.md of the current checkout
#   X.Y/index.html      SPEC.md of the latest vX.Y.* tag, for each X.Y
#   index.html          redirect to latest/
# Needs pandoc and git (with the tags fetched).

set -eu
OUT=${1:?usage: site/build.sh OUTPUT_DIR}
cd "$(dirname "$0")/.."
rm -rf "$OUT" && mkdir -p "$OUT/latest"

render() { # render TITLE OUTPUT_FILE < markdown
    pandoc --from gfm --to html5 --standalone --toc \
        --metadata pagetitle="$1" --css ../style.css -o "$2"
}

cp site/style.css "$OUT/style.css"
render "Flow-LD specification (latest)" "$OUT/latest/index.html" < SPEC.md

# the latest patch tag of each X.Y
for minor in $(git tag --list 'v*' | sed -n 's/^v\([0-9]*\.[0-9]*\)\..*/\1/p' | sort -u -t. -k1,1n -k2,2n); do
    tag=$(git tag --list "v$minor.*" | sort -t. -k3,3n | tail -n 1)
    mkdir -p "$OUT/$minor"
    git show "$tag:SPEC.md" | render "Flow-LD specification $minor" "$OUT/$minor/index.html"
done

cat > "$OUT/index.html" <<'HTML'
<!DOCTYPE html>
<meta charset="utf-8">
<title>Flow-LD</title>
<meta http-equiv="refresh" content="0; url=latest/">
<a href="latest/">Flow-LD specification</a>
HTML
