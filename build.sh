#!/bin/bash
# Rebuild MinimalRing.prg for Fenix 9 Pro 47mm (fenix9pro47mm).
# Uses the locally downloaded JDK + Connect IQ SDK 9.3.1 in ./toolchain and the
# reconstructed device profile in ./.connectiq/Devices (copied to
# ~/.Garmin/ConnectIQ/Devices). No Garmin account needed for this build.
set -e
cd "$(dirname "$0")"
# A glyph missing from fonts.xml filter is silently dropped by the
# compiler and renders as a hollow box on device (v40); fail early.
python3 check_fonts.py
export JAVA_HOME="$PWD/toolchain/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
# monkeyc looks for device profiles under $user.home/.Garmin/ConnectIQ/Devices
export JAVA_TOOL_OPTIONS="-Duser.home=$HOME"
mkdir -p "$HOME/.Garmin/ConnectIQ/Devices/fenix9pro47mm"
cp .connectiq/Devices/fenix9pro47mm/compiler.json "$HOME/.Garmin/ConnectIQ/Devices/fenix9pro47mm/"
./toolchain/ciq-sdk/bin/monkeyc -f monkey.jungle \
  -o "$HOME/workspace/your_files/fenix-faceit/MinimalRing.prg" \
  -y developer_key.der -d fenix9pro47mm -r -w
