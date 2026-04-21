#!/bin/sh
# ci_post_clone.sh - Runs after Xcode Cloud clones the repo
# Auto-increments the build number using the Xcode Cloud build counter so
# every uploaded archive has a unique build number.

set -e

if [ -n "$CI_BUILD_NUMBER" ]; then
  PROJECT_FILE="$CI_WORKSPACE/apps/ios/Seenic/Seenic.xcodeproj/project.pbxproj"
  if [ -f "$PROJECT_FILE" ]; then
    sed -i '' "s/CURRENT_PROJECT_VERSION = 1;/CURRENT_PROJECT_VERSION = $CI_BUILD_NUMBER;/g" "$PROJECT_FILE"
    echo "Build number set to $CI_BUILD_NUMBER"
  else
    echo "Warning: project.pbxproj not found at $PROJECT_FILE"
  fi
fi
