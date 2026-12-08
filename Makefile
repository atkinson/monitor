# monitor — build the ddcx/hdr CLIs and the Monitor menu-bar app.
#
# Shared core: Sources/DDC.swift + Sources/HDR.swift are compiled into both
# the CLIs (swiftc) and the MonitorApp Xcode target. The app target sees them
# through file symlinks in MonitorApp/MonitorApp/ (Xcode's synchronized folder
# ignores symlinked directories but follows per-file symlinks) — one inode,
# zero duplication. Keep Sources/ free of top-level code (CLI fronts are
# @main under cli/).
#
# NOTE: cli front basenames must not case-collide with Sources/ basenames —
# swiftc's batch-mode objects are named after file basenames and APFS is
# case-insensitive (cli/hdr.swift vs Sources/HDR.swift overwrote each other).
#
#   make            CLIs only (./ddcx, ./hdr) — fast, no Xcode
#   make app        Release .app in build/DerivedData/Build/Products/Release
#   make run        build + open the app
#   make install    CLIs + app into PATH (/opt/homebrew/bin) and /Applications
#   make uninstall  remove what `make install` put there
#   make clean      remove binaries and build/

DDC_SRC = Sources/DDC.swift Sources/HDR.swift
SWIFT   = xcrun swiftc
SWIFT_LANG = -swift-version 6

PROJECT   = MonitorApp/MonitorApp.xcodeproj
SCHEME    = MonitorApp
CONFIG   ?= Release
DERIVED   = build/DerivedData
APP_BUILD = $(DERIVED)/Build/Products/$(CONFIG)/MonitorApp.app
# Pick the local run destination explicitly; without this xcodebuild warns
# that several macOS destinations match.
ARCH      = $(shell uname -m)

APP_DIR  ?= /Applications
APP_NAME ?= Monitor.app
PREFIX   ?= $(shell if [ -d /opt/homebrew ]; then echo /opt/homebrew; else echo /usr/local; fi)

all: ddcx hdr

ddcx: cli/ddcx-cli.swift $(DDC_SRC)
	$(SWIFT) $(SWIFT_LANG) -O -parse-as-library -o ddcx cli/ddcx-cli.swift $(DDC_SRC)

hdr: cli/hdr-cli.swift Sources/HDR.swift
	$(SWIFT) $(SWIFT_LANG) -O -parse-as-library -o hdr cli/hdr-cli.swift Sources/HDR.swift

# Always let xcodebuild do its own incremental work; it is a no-op when clean.
app:
	@mkdir -p $(DERIVED)
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIG) \
		-destination 'platform=macOS,arch=$(ARCH)' \
		-derivedDataPath $(DERIVED) -quiet build

run: app
	open "$(APP_BUILD)"

install: all app
	install -d "$(PREFIX)/bin"
	install -m 0755 ddcx hdr "$(PREFIX)/bin"
	@test -n "$(APP_DIR)" && test -n "$(APP_NAME)"
	rm -rf "$(APP_DIR)/$(APP_NAME)"
	ditto "$(APP_BUILD)" "$(APP_DIR)/$(APP_NAME)"
	@echo "installed: $(PREFIX)/bin/{ddcx,hdr}, $(APP_DIR)/$(APP_NAME)"

uninstall:
	@test -n "$(APP_DIR)" && test -n "$(APP_NAME)"
	rm -f "$(PREFIX)/bin/ddcx" "$(PREFIX)/bin/hdr"
	rm -rf "$(APP_DIR)/$(APP_NAME)"

clean:
	rm -f ddcx hdr
	rm -rf build

.PHONY: all app run install uninstall clean
