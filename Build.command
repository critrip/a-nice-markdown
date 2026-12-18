#!/bin/zsh -l
# Double-click in Finder: builds "A Nice Markdown.app" and writes the log to build.log
cd "$(dirname "$0")"
{ echo "=== $(date)"; ./build.sh; echo "EXIT=$?"; } 2>&1 | tee build.log
