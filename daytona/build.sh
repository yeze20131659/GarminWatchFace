#!/bin/bash
set -e
cd "$(dirname "$0")"
export JAVA_HOME="$PWD/../toolchain/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
export JAVA_TOOL_OPTIONS="-Duser.home=$HOME"
mkdir -p "$HOME/.Garmin/ConnectIQ/Devices/fenix9pro47mm"
cp ../.connectiq/Devices/fenix9pro47mm/compiler.json "$HOME/.Garmin/ConnectIQ/Devices/fenix9pro47mm/"
../toolchain/ciq-sdk/bin/monkeyc -f monkey.jungle -o "$HOME/workspace/your_files/fenix-faceit/DaytonaGold.prg" -y ../developer_key.der -d fenix9pro47mm -r -w
