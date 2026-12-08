#!/bin/sh
# Builds the comparison tool from the app's own sources and runs it. Needs macOS 27 with Apple Intelligence turned on.
set -e
cd "$(dirname "$0")"
mkdir -p .build
swiftc -parse-as-library -O eval.swift ../../Tegami/Services/AppleExplainer.swift ../../Tegami/Services/LetterFacts.swift ../../Tegami/Models/Explanation.swift -o .build/apple-eval
.build/apple-eval "$@"
