#!/bin/bash
# SafeReturn — one-command GitHub setup
# Run this from the SafeReturn folder: bash setup.sh
# Requires: git, a GitHub PAT with Contents + Workflows + Pull Requests write access

set -e

REPO_URL="https://github.com/duncansweetland/SafeReturn.git"

echo "=== SafeReturn GitHub Setup ==="
echo ""

# 1. Initialise git if needed
if [ ! -d ".git" ]; then
  echo "Initialising git repository..."
  git init
  git branch -M main
fi

# 2. Configure identity (uses global config if already set)
if [ -z "$(git config user.email)" ]; then
  git config user.email "duncan.ross.sweetland@gmail.com"
  git config user.name "Duncan Sweetland"
fi

# 3. Add remote if not already present
if ! git remote get-url origin &>/dev/null; then
  echo "Adding remote origin..."
  git remote add origin "$REPO_URL"
fi

# 4. Stage all files
echo "Staging files..."
git add .

# 5. Initial commit
echo "Creating initial commit..."
git commit -m "feat: initial SafeReturn project scaffold

MVVM-C architecture with Swift stubs for all 10 JIRA epics.

Includes:
- AppDelegate + BGTaskScheduler registration (SR-7)
- AppCoordinator / GeofenceCoordinator / AdminCoordinator (SR-6, SR-1)
- GeofenceService with two-stage polygon hit-test (SR-1, SR-11 to SR-14)
- SpeechService with Bluetooth hearing aid routing (SR-2, SR-15 to SR-21)
- GestureService — pedometer + magnetometer fusion (SR-3)
- RouteService — Google Maps + OSM + MapKit layered approach (SR-4)
- NotificationService — Twilio SMS + CallKit (SR-5)
- DataService — CoreData stack with NSFileProtectionCompleteUnlessOpen (SR-8)
- KeychainService — secure credential storage (SR-50)
- AlertView, AdminView, OnboardingView (SR-2, SR-6, SR-9)
- Unit tests: GeofenceServiceTests, KeychainServiceTests (SR-10, SR-56)
- Package.swift, .gitignore, .swiftlint.yml

TODO markers guide Developer Bot to SR story implementations.
"

# 6. Push main branch
echo "Pushing main branch..."
git push -u origin main

# 7. Create epic feature branches
echo ""
echo "Creating epic feature branches..."
EPICS=(
  "feature/SR-1-geofence-engine"
  "feature/SR-2-voice-alert-system"
  "feature/SR-3-gesture-detection"
  "feature/SR-4-routing-engine"
  "feature/SR-5-notifications-communications"
  "feature/SR-6-caregiver-admin-ui"
  "feature/SR-7-background-execution"
  "feature/SR-8-data-security"
  "feature/SR-9-onboarding-accessibility"
  "feature/SR-10-testing-qa"
)

for branch in "${EPICS[@]}"; do
  git checkout -b "$branch"
  git push -u origin "$branch"
  git checkout main
  echo "  ✓ $branch"
done

echo ""
echo "=== Setup complete! ==="
echo ""
echo "Repository:     $REPO_URL"
echo "Default branch: main"
echo "Epic branches:  10 created (feature/SR-1 through feature/SR-10)"
echo ""
echo "Next: open SafeReturn/ in Xcode, add your bundle ID,"
echo "then assign Sprint 1 stories in JIRA."
