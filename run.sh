#!/usr/bin/env bash
#
# One command to get a working MagicBlox project running.
#
#   ./run.sh doctor                 check which tools you have for each platform
#   ./run.sh worker                 run the MagicBlox Worker on this computer
#   ./run.sh ios                    build and launch the iOS starter app
#   ./run.sh android                build and launch the Android starter app
#   ./run.sh react-native ios       build and launch the React Native starter app
#   ./run.sh react-native android
#   ./run.sh stop                   stop the Worker this script left running
#
# The app commands start the Worker for you if it is not running yet, so
# `./run.sh ios` on its own is enough. See GETTING_STARTED.md for the details.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
WORKER_DIR="$ROOT/worker"
STATE_DIR="$ROOT/.run"
PORT="${MAGICBLOX_WORKER_PORT:-8787}"
WORKER_URL="http://localhost:$PORT"

IOS_BUNDLE_ID="com.MagicBlox.MagicBloxSwift-Example"
ANDROID_APP_ID="com.magicblox.sample"

# Options (set by parse_options)
DEV_MODE=false
LOCAL_ONLY=false
BOOK_ID=""
ACCESS_TOKEN=""

# ----------------------------------------------------------------- output

if [[ -t 1 ]]; then
  BOLD=$'\033[1m'; RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RESET=$'\033[0m'
else
  BOLD=""; RED=""; GREEN=""; YELLOW=""; RESET=""
fi

step() { echo "${BOLD}==> $*${RESET}"; }
info() { echo "    $*"; }
warn() { echo "${YELLOW}warning:${RESET} $*" >&2; }
die()  { echo "${RED}error:${RESET} $*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<EOF
Usage: ./run.sh <command> [options]

Commands
  doctor                     Check which tools are installed for each platform
  worker                     Run the Worker here, in this terminal ($WORKER_URL)
  ios                        Build the iOS starter and launch it in the Simulator
  android                    Build the Android starter and launch it on an emulator or device
  react-native ios|android   Build and launch the React Native starter
  stop                       Stop the Worker that an app command left running
  help                       Show this text

Options
  --dev             Use the MagicBlox dev API. Needs ENDPOINT=direct in
                    worker/.dev.vars: the dev API is not on RapidAPI
  --localhost       Keep the Worker private to this computer. By default it
                    listens on all network interfaces (0.0.0.0) so that phones
                    on the same Wi-Fi can reach it too
  --book <id>       Book to open                       (ios, android)
  --token <token>   Use this MagicBlox access token and call the MagicBlox
                    API directly, without the Worker   (ios, android)

Starter apps
  iOS            ios/Example
  Android        android/sample
  React Native   react-native/example
EOF
}

parse_options() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dev)   DEV_MODE=true ;;
      --localhost) LOCAL_ONLY=true ;;
      --book)  [[ $# -ge 2 ]] || die "--book needs a book id"; BOOK_ID="$2"; shift ;;
      --token) [[ $# -ge 2 ]] || die "--token needs an access token"; ACCESS_TOKEN="$2"; shift ;;
      *)       die "unknown option: $1 (see ./run.sh help)" ;;
    esac
    shift
  done
  if [[ -n "$BOOK_ID" && ! "$BOOK_ID" =~ ^[0-9]+$ ]]; then
    die "--book must be a number"
  fi
}

# ------------------------------------------------------------------ tools

node_major() { node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0; }

require_node() {
  have node && have npm || die "Node.js is not installed. Install version 22 or newer from https://nodejs.org"
  [[ "$(node_major)" -ge 22 ]] || die "Node.js 22 or newer is needed (found $(node --version))"
}

require_mac() {
  [[ "$(uname -s)" == "Darwin" ]] || die "iOS apps can only be built on a Mac"
  have xcodebuild && have xcrun || die "Xcode is not installed. Install it from the Mac App Store, then open it once"
}

require_cocoapods() {
  have pod || die "CocoaPods is not installed. Install it with: brew install cocoapods"
}

# Finds the Android SDK and puts adb on the PATH.
require_android() {
  have java || die "Java is not installed. Install JDK 17, for example with Android Studio"
  local candidate
  if [[ -z "${ANDROID_HOME:-}" ]]; then
    for candidate in "${ANDROID_SDK_ROOT:-}" "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
      if [[ -n "$candidate" && -d "$candidate" ]]; then
        export ANDROID_HOME="$candidate"
        break
      fi
    done
  fi
  [[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME" ]] \
    || die "The Android SDK was not found. Install Android Studio, or set ANDROID_HOME"
  export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
  have adb || die "adb was not found in $ANDROID_HOME/platform-tools. Install 'Android SDK Platform-Tools' in Android Studio"
}

android_device_count() {
  adb devices | awk 'NR > 1 && $2 == "device"' | wc -l | tr -d ' '
}

# Makes sure one emulator or device is connected, starting an emulator if needed.
require_android_device() {
  adb start-server >/dev/null 2>&1 || true
  if [[ "$(android_device_count)" -gt 0 ]]; then
    return
  fi

  local avd=""
  if have emulator; then
    avd="$(emulator -list-avds 2>/dev/null | grep -v '^INFO' | head -n 1 || true)"
  fi
  [[ -n "$avd" ]] || die "No Android emulator or device found. Create an emulator in Android Studio (Device Manager), or plug in a device with USB debugging on"

  step "Starting Android emulator $avd"
  mkdir -p "$STATE_DIR"
  nohup emulator -avd "$avd" >"$STATE_DIR/emulator.log" 2>&1 &
  adb wait-for-device
  local waited=0
  until [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; do
    sleep 2
    waited=$((waited + 2))
    [[ $waited -lt 240 ]] || die "The emulator did not finish starting. See $STATE_DIR/emulator.log"
  done
}

# ----------------------------------------------------------------- worker

worker_healthy() {
  curl --silent --fail --max-time 2 "$WORKER_URL/health" >/dev/null 2>&1
}

worker_mode() { if $DEV_MODE; then echo dev; else echo production; fi; }

# Where the Worker gets its data, in words.
worker_upstream_label() {
  if [[ "$(worker_endpoint)" == "rapidapi" ]]; then
    echo "MagicBlox through RapidAPI"
  else
    echo "MagicBlox $(worker_mode) API, direct"
  fi
}

# Which network interfaces the Worker listens on.
worker_bind() { if $LOCAL_ONLY; then echo localhost; else echo 0.0.0.0; fi; }

# What is recorded about a running Worker, to know when it must be restarted.
worker_state() { echo "$(worker_endpoint) $(worker_mode) $(worker_bind)"; }

# This computer's address on the local network, or nothing if it has none.
lan_ip() {
  local ip="" iface=""
  if [[ "$(uname -s)" == "Darwin" ]]; then
    iface="$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}' | head -n 1 || true)"
    if [[ -n "$iface" ]]; then ip="$(ipconfig getifaddr "$iface" 2>/dev/null || true)"; fi
    if [[ -z "$ip" ]]; then ip="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"; fi
  else
    ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
  fi
  echo "$ip"
}

# Says where apps can reach the Worker.
print_worker_addresses() {
  info "Simulators, emulators, Android over USB:  $WORKER_URL"
  if $LOCAL_ONLY; then
    info "Private to this computer (--localhost): phones on Wi-Fi cannot reach it."
    return
  fi
  local ip
  ip="$(lan_ip)"
  if [[ -n "$ip" ]]; then
    info "Phones on the same Wi-Fi:                 http://$ip:$PORT"
  else
    info "Phones on the same Wi-Fi: use this computer's network address with port $PORT."
  fi
  info "While it runs, anyone on this network can read books through it. Use --localhost to prevent that."
}

RAPIDAPI_PAGE="https://rapidapi.com/superdad-apps-superdad-apps-default/api/magicblox"

# Reads a setting from worker/.dev.vars (empty when it is not there).
dev_var() {
  local vars="$WORKER_DIR/.dev.vars"
  [[ -f "$vars" ]] || return 0
  sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$vars" | tail -n 1 | tr -d '\r' \
    | sed -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/"
}

# Which MagicBlox API the local Worker uses: rapidapi (the default) or direct.
worker_endpoint() {
  local endpoint
  endpoint="$(dev_var ENDPOINT | tr '[:upper:]' '[:lower:]')"
  echo "${endpoint:-rapidapi}"
}

# Asks for a value without showing it. Usage: ask_secret "label" VARIABLE
ask_secret() {
  local value=""
  read -r -s -p "    $1 (not shown): " value
  echo
  printf -v "$2" '%s' "$value"
}

# Writes worker/.dev.vars the first time, asking for what is missing.
create_dev_vars() {
  local vars="$WORKER_DIR/.dev.vars"
  local endpoint="${ENDPOINT:-}" rapid_key="${RAPID_API_KEY:-}"
  local app_id="${MAGICBLOX_APP_ID:-}" secret_key="${MAGICBLOX_SECRET_KEY:-}"
  endpoint="$(echo "$endpoint" | tr '[:upper:]' '[:lower:]')"

  step "Setting up the Worker (worker/.dev.vars)"

  # The dev API is not on RapidAPI.
  if $DEV_MODE; then endpoint="direct"; fi

  if [[ -z "$endpoint" ]]; then
    if [[ -n "$rapid_key" ]]; then
      endpoint="rapidapi"
    elif [[ -n "$app_id" && -n "$secret_key" ]]; then
      endpoint="direct"
    elif [[ -t 0 ]]; then
      info "Where should the Worker get MagicBlox data from?"
      info "  1) RapidAPI (default)   you have a RapidAPI key for MagicBlox"
      info "  2) MagicBlox directly   you have an appId and secretKey from MagicBlox"
      local choice=""
      read -r -p "    Choose 1 or 2 [1]: " choice
      if [[ "$choice" == "2" ]]; then endpoint="direct"; else endpoint="rapidapi"; fi
    else
      die "worker/.dev.vars is missing. Copy worker/.dev.vars.example to worker/.dev.vars and fill it in"
    fi
  fi

  case "$endpoint" in
    rapidapi)
      if [[ -z "$rapid_key" ]]; then
        [[ -t 0 ]] || die "Set RAPID_API_KEY, or create worker/.dev.vars from worker/.dev.vars.example"
        info "Enter your RapidAPI key for MagicBlox ($RAPIDAPI_PAGE)."
        ask_secret "RapidAPI key" rapid_key
      fi
      [[ -n "$rapid_key" ]] || die "A RapidAPI key is needed"
      ;;
    direct)
      if [[ -z "$app_id" || -z "$secret_key" ]]; then
        [[ -t 0 ]] || die "Set MAGICBLOX_APP_ID and MAGICBLOX_SECRET_KEY, or create worker/.dev.vars from worker/.dev.vars.example"
        info "Enter the appId and secretKey MagicBlox gave you."
        read -r -p "    appId: " app_id
        ask_secret "secretKey" secret_key
      fi
      [[ -n "$app_id" && -n "$secret_key" ]] || die "Both an appId and a secretKey are needed"
      ;;
    *)
      die "ENDPOINT must be rapidapi or direct, not \"$endpoint\""
      ;;
  esac

  ( umask 077
    {
      echo "# Which MagicBlox API the Worker uses: rapidapi or direct."
      echo "ENDPOINT=$endpoint"
      if [[ "$endpoint" == "rapidapi" ]]; then
        echo "RAPID_API_KEY=$rapid_key"
      else
        echo "MAGICBLOX_APP_ID=$app_id"
        echo "MAGICBLOX_SECRET_KEY=$secret_key"
      fi
      echo "# Local testing only: /token gives a session token to anyone who asks."
      echo "ALLOW_UNAUTHENTICATED=true"
    } > "$vars" )
  info "Saved on this computer only; git ignores that file."
}

# Makes sure an existing worker/.dev.vars has what its ENDPOINT needs.
check_dev_vars() {
  local vars="$WORKER_DIR/.dev.vars" endpoint
  endpoint="$(worker_endpoint)"

  # A file from before ENDPOINT existed: it has MagicBlox credentials and
  # nothing else. RapidAPI is the default now, so settle which one to use.
  if [[ -z "$(dev_var ENDPOINT)" && -z "$(dev_var RAPID_API_KEY)" && -n "$(dev_var MAGICBLOX_APP_ID)" ]]; then
    step "worker/.dev.vars has no ENDPOINT setting"
    local rapid_key=""
    if [[ -t 0 ]] && ! $DEV_MODE; then
      info "The Worker now uses RapidAPI by default. Enter your RapidAPI key for MagicBlox,"
      info "or just press Enter to keep using the appId and secretKey already in the file."
      ask_secret "RapidAPI key" rapid_key
    fi
    if [[ -n "$rapid_key" ]]; then
      printf '\nENDPOINT=rapidapi\nRAPID_API_KEY=%s\n' "$rapid_key" >> "$vars"
      info "Added ENDPOINT=rapidapi and your key."
    else
      printf '\nENDPOINT=direct\n' >> "$vars"
      info "Added ENDPOINT=direct, so the Worker keeps using your appId and secretKey."
    fi
    endpoint="$(worker_endpoint)"
  fi

  case "$endpoint" in
    rapidapi)
      local key
      key="$(dev_var RAPID_API_KEY)"
      if [[ -z "$key" || "$key" == "your-rapidapi-key" ]]; then
        die "worker/.dev.vars says ENDPOINT=rapidapi (the default) but has no RAPID_API_KEY. Add your key from $RAPIDAPI_PAGE, or set ENDPOINT=direct to use an appId and secretKey"
      fi
      if $DEV_MODE; then
        die "--dev needs ENDPOINT=direct in worker/.dev.vars, with your dev appId and secretKey: the MagicBlox dev API is not on RapidAPI"
      fi
      ;;
    direct)
      if [[ -z "$(dev_var MAGICBLOX_APP_ID)" || -z "$(dev_var MAGICBLOX_SECRET_KEY)" ]]; then
        die "worker/.dev.vars says ENDPOINT=direct but MAGICBLOX_APP_ID or MAGICBLOX_SECRET_KEY is missing"
      fi
      ;;
    *)
      die "ENDPOINT in worker/.dev.vars must be rapidapi or direct, not \"$endpoint\""
      ;;
  esac
}

# Installs the Worker's dependencies and makes sure its settings are complete.
prepare_worker() {
  require_node
  if [[ ! -d "$WORKER_DIR/node_modules" ]]; then
    step "Installing the Worker's dependencies"
    (cd "$WORKER_DIR" && npm install --no-audit --no-fund)
  fi

  if [[ ! -f "$WORKER_DIR/.dev.vars" ]]; then
    create_dev_vars
  fi
  check_dev_vars
}

worker_command() {
  # Printed one argument per line so callers can read it into an array.
  echo "$WORKER_DIR/node_modules/.bin/wrangler"
  echo "dev"
  echo "--port"
  echo "$PORT"
  if ! $LOCAL_ONLY; then
    # Listen on every network interface, not just localhost. Phones on the
    # same Wi-Fi need this, and so do some simulator and emulator setups.
    echo "--ip"
    echo "0.0.0.0"
  fi
  if $DEV_MODE; then
    echo "--env"
    echo "dev"
  fi
}

# Does what an app does: gets a session token, then reads /categories with it.
# This catches a wrong key or wrong credentials before any app is built.
check_worker_token() {
  local endpoint what answer status token
  endpoint="$(worker_endpoint)"
  if [[ "$endpoint" == "rapidapi" ]]; then
    what="RapidAPI"
  else
    what="the MagicBlox $(worker_mode) API"
  fi

  answer="$(curl --silent --max-time 20 --write-out '\n%{http_code}' --request POST "$WORKER_URL/token" || true)"
  status="$(printf '%s\n' "$answer" | tail -n 1)"
  case "$status" in
    200) ;;
    401) die "The Worker refused the request. For local testing worker/.dev.vars must contain ALLOW_UNAUTHENTICATED=true" ;;
    502)
      if [[ "$endpoint" == "rapidapi" ]]; then
        die "The Worker is running but its RapidAPI settings are incomplete. Check ENDPOINT and RAPID_API_KEY in worker/.dev.vars, run ./run.sh stop, and try again. Details: .run/worker.log"
      fi
      die "The Worker is running but could not sign in to $what. Usually the appId or secretKey in worker/.dev.vars is wrong. Fix that file (or delete it to be asked again), run ./run.sh stop, and try again. Details: .run/worker.log"
      ;;
    *)   die "The Worker answered /token with status $status. See $STATE_DIR/worker.log" ;;
  esac

  token="$(printf '%s\n' "$answer" | sed '$d' | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{process.stdout.write(JSON.parse(s).accessToken||"")}catch{}})')"
  [[ -n "$token" ]] || die "The Worker's /token answer had no accessToken in it. See $STATE_DIR/worker.log"

  status="$(curl --silent --output /dev/null --write-out '%{http_code}' --max-time 20 \
    --header "Authorization: Bearer $token" "$WORKER_URL/categories" || true)"
  case "$status" in
    200) info "The Worker is issuing session tokens and reading from MagicBlox through $what." ;;
    502)
      if [[ "$endpoint" == "rapidapi" ]]; then
        die "RapidAPI refused the Worker's request or could not be reached. Either RAPID_API_KEY in worker/.dev.vars is wrong, or that RapidAPI account is not subscribed to MagicBlox ($RAPIDAPI_PAGE). Fix it, run ./run.sh stop, and try again. Details: .run/worker.log"
      fi
      die "MagicBlox refused the Worker's request or could not be reached. Check the appId and secretKey in worker/.dev.vars, run ./run.sh stop, and try again. Details: .run/worker.log"
      ;;
    429) warn "$what says the request limit is reached right now; continuing" ;;
    *)   warn "/categories answered $status through $what; continuing. If books do not load, see .run/worker.log" ;;
  esac
}

# Starts the Worker in the background unless one is already answering.
ensure_worker() {
  prepare_worker
  mkdir -p "$STATE_DIR"

  if worker_healthy; then
    local running_state=""
    [[ -f "$STATE_DIR/worker.mode" ]] && running_state="$(cat "$STATE_DIR/worker.mode")"
    if [[ -n "$running_state" && "$running_state" != "$(worker_state)" ]]; then
      step "Restarting the Worker with its new settings"
      stop_worker
    else
      step "The Worker is already running at $WORKER_URL"
      check_worker_token
      return
    fi
  fi

  step "Starting the Worker at $WORKER_URL ($(worker_upstream_label))"
  local cmd=() line
  while IFS= read -r line; do cmd+=("$line"); done < <(worker_command)
  ( cd "$WORKER_DIR" || exit 1
    nohup "${cmd[@]}" >"$STATE_DIR/worker.log" 2>&1 &
    echo $! >"$STATE_DIR/worker.pid" )
  worker_state >"$STATE_DIR/worker.mode"

  local waited=0
  until worker_healthy; do
    sleep 1
    waited=$((waited + 1))
    if [[ $waited -ge 60 ]]; then
      tail -n 20 "$STATE_DIR/worker.log" >&2 || true
      die "The Worker did not start. The end of its log is above ($STATE_DIR/worker.log)"
    fi
  done
  info "Running in the background. Log: .run/worker.log   Stop it with: ./run.sh stop"
  print_worker_addresses
  check_worker_token
}

stop_worker() {
  local pid=""
  [[ -f "$STATE_DIR/worker.pid" ]] && pid="$(cat "$STATE_DIR/worker.pid")"
  if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
    pkill -P "$pid" 2>/dev/null || true
    kill "$pid" 2>/dev/null || true
    local waited=0
    while kill -0 "$pid" 2>/dev/null && [[ $waited -lt 10 ]]; do
      sleep 1
      waited=$((waited + 1))
    done
    echo "Stopped the Worker."
  else
    echo "No Worker started by this script is running."
  fi
  rm -f "$STATE_DIR/worker.pid" "$STATE_DIR/worker.mode"
}

cmd_worker() {
  parse_options "$@"
  prepare_worker
  if worker_healthy; then
    die "Something is already answering at $WORKER_URL. If this script started it, run ./run.sh stop first"
  fi
  step "Starting the Worker at $WORKER_URL ($(worker_upstream_label)). Press Ctrl+C to stop"
  print_worker_addresses
  local cmd=() line
  while IFS= read -r line; do cmd+=("$line"); done < <(worker_command)
  cd "$WORKER_DIR"
  exec "${cmd[@]}"
}

# -------------------------------------------------------------------- iOS

# Prints the id of a booted iPhone simulator, booting one if none is running.
ios_simulator() {
  local udid
  udid="$(xcrun simctl list devices booted | grep -E 'iPhone' | grep -oE '[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}' | head -n 1 || true)"
  if [[ -z "$udid" ]]; then
    udid="$(xcrun simctl list devices available | grep -E '^ +iPhone' | grep -oE '[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}' | head -n 1 || true)"
    [[ -n "$udid" ]] || die "No iPhone simulator found. Add one in Xcode > Settings > Components"
    xcrun simctl boot "$udid" >/dev/null 2>&1 || true
  fi
  open -a Simulator >/dev/null 2>&1 || true
  xcrun simctl bootstatus "$udid" -b >/dev/null
  echo "$udid"
}

cmd_ios() {
  parse_options "$@"
  require_mac
  require_cocoapods
  if [[ -z "$ACCESS_TOKEN" ]]; then ensure_worker; fi

  local example="$ROOT/ios/Example"
  step "Installing the iOS starter's pods"
  (cd "$example" && pod install)

  step "Finding an iPhone simulator"
  local udid
  udid="$(ios_simulator)"

  step "Building the iOS starter (ios/Example)"
  (cd "$example" && xcodebuild \
      -workspace "Reader Example.xcworkspace" \
      -scheme "Reader Example" \
      -configuration Debug \
      -destination "platform=iOS Simulator,id=$udid" \
      -derivedDataPath Build \
      -quiet \
      build)

  local app="$example/Build/Build/Products/Debug-iphonesimulator/Reader Example.app"
  [[ -d "$app" ]] || die "The build finished but the app was not found at $app"

  step "Launching it in the Simulator"
  local args=()
  if [[ -n "$ACCESS_TOKEN" ]]; then
    args+=(-MagicBloxAccessToken "$ACCESS_TOKEN")
  else
    args+=(-MagicBloxWorkerURL "$WORKER_URL")
  fi
  if [[ -n "$BOOK_ID" ]]; then args+=(-MagicBloxBookNid "$BOOK_ID"); fi
  if $DEV_MODE; then args+=(-MagicBloxDevMode YES); fi

  xcrun simctl install "$udid" "$app"
  xcrun simctl terminate "$udid" "$IOS_BUNDLE_ID" >/dev/null 2>&1 || true
  xcrun simctl launch "$udid" "$IOS_BUNDLE_ID" "${args[@]}" >/dev/null

  echo
  echo "${GREEN}The iOS starter is running.${RESET} Tap \"Show Book\" in the Simulator."
  echo "Project to build on: ios/Example/Reader Example.xcworkspace"
}

# ---------------------------------------------------------------- Android

cmd_android() {
  parse_options "$@"
  require_android
  require_android_device
  if [[ -z "$ACCESS_TOKEN" ]]; then
    ensure_worker
    # Makes http://localhost:$PORT on the device reach this computer.
    adb reverse "tcp:$PORT" "tcp:$PORT" >/dev/null
  fi

  step "Building and installing the Android starter (android/sample)"
  (cd "$ROOT/android" && ./gradlew :sample:installDebug)

  step "Launching it"
  local args=(--ez dev_mode "$DEV_MODE")
  if [[ -n "$ACCESS_TOKEN" ]]; then
    args+=(--es access_token "$ACCESS_TOKEN")
  else
    args+=(--es worker_url "$WORKER_URL")
  fi
  if [[ -n "$BOOK_ID" ]]; then args+=(--ei book_id "$BOOK_ID"); fi

  adb shell am force-stop "$ANDROID_APP_ID" >/dev/null 2>&1 || true
  adb shell am start -n "$ANDROID_APP_ID/.ui.main.MainActivity" "${args[@]}" >/dev/null

  echo
  echo "${GREEN}The Android starter is running.${RESET} Tap \"Start Magic Blox\" on the device."
  echo "Project to build on: open the android folder in Android Studio (module: sample)"
}

# ----------------------------------------------------------- React Native

METRO_PORT=8081

# Stops if another project's React Native dev server (Metro) holds the port.
# The starter would otherwise load that project's JavaScript and fail with
# "has not been registered" or "React Native version mismatch".
check_metro_port() {
  local example="$1" headers root ours
  headers="$(curl --silent --max-time 2 --dump-header - --output /dev/null "http://localhost:$METRO_PORT/status" 2>/dev/null || true)"
  if [[ -z "$headers" ]]; then
    return  # nothing is using the port; React Native starts its own server
  fi
  root="$(printf '%s\n' "$headers" | tr -d '\r' | awk 'tolower($1) == "x-react-native-project-root:" { sub(/^[^:]*: */, ""); print }' | sed 's/%20/ /g')"
  ours="$(cd "$example" && pwd -P)"
  if [[ -z "$root" ]]; then
    die "Port $METRO_PORT is in use by another program, and React Native's dev server needs it. Stop that program and run this again. To see what it is: lsof -i tcp:$METRO_PORT"
  fi
  if [[ "$root" != "$ours" && "$root" != "$example" ]]; then
    die "Another React Native project's dev server (Metro) is running on port $METRO_PORT, from $root. The starter would load that project's code. Stop it (Ctrl+C in its terminal window) and run this again"
  fi
}

cmd_react_native() {
  local platform="${1:-}"
  [[ "$platform" == "ios" || "$platform" == "android" ]] \
    || die "say which platform: ./run.sh react-native ios   or   ./run.sh react-native android"
  shift
  parse_options "$@"
  if [[ -n "$BOOK_ID" || -n "$ACCESS_TOKEN" ]]; then
    warn "--book and --token are not used by the React Native starter; set them in the app"
  fi

  require_node
  local example="$ROOT/react-native/example"
  if [[ "$platform" == "ios" ]]; then
    require_mac
    require_cocoapods
  else
    require_android
    require_android_device
  fi

  check_metro_port "$example"
  ensure_worker

  if [[ ! -d "$example/node_modules" ]]; then
    step "Installing the React Native starter's dependencies"
    (cd "$example" && npm install --no-audit --no-fund)
  fi

  if [[ "$platform" == "ios" ]]; then
    step "Installing the React Native starter's pods"
    (cd "$example/ios" && pod install)

    step "Building and launching the React Native starter on iOS"
    (cd "$example" && npx react-native run-ios)
  else
    # The React Native module needs the native Android reader. Until it is on
    # Maven Central it is built here and put in the local Maven repository.
    local reader_version
    reader_version="$(sed -n 's/^VERSION_NAME=//p' "$ROOT/android/gradle.properties")"
    step "Building the native Android reader $reader_version into your local Maven repository"
    (cd "$ROOT/android" && ./gradlew :MagicBloxReader:publishReleasePublicationToMavenLocal)
    export ORG_GRADLE_PROJECT_magicbloxReaderVersion="$reader_version"

    adb reverse "tcp:$PORT" "tcp:$PORT" >/dev/null

    step "Building and launching the React Native starter on Android"
    (cd "$example" && npx react-native run-android)
  fi

  echo
  echo "${GREEN}The React Native starter is running.${RESET} Tap \"Open book\"."
  echo "Project to build on: react-native/example (start with App.tsx)"
}

# ----------------------------------------------------------------- doctor

check() {
  # check <label> <ok: true|false> <detail or how to fix>
  if [[ "$2" == "true" ]]; then
    echo "  ${GREEN}ok${RESET}       $1  $3"
  else
    echo "  ${RED}missing${RESET}  $1  $3"
  fi
}

cmd_doctor() {
  echo "${BOLD}Worker and React Native${RESET}"
  if have node; then
    if [[ "$(node_major)" -ge 22 ]]; then check "Node.js" true "$(node --version)"
    else check "Node.js" false "found $(node --version), need 22 or newer (https://nodejs.org)"; fi
  else
    check "Node.js" false "install version 22 or newer from https://nodejs.org"
  fi
  if [[ -f "$WORKER_DIR/.dev.vars" ]]; then check "Worker settings" true "worker/.dev.vars (ENDPOINT=$(worker_endpoint))"
  else check "Worker settings" false "you will be asked for your RapidAPI key (or appId and secretKey) on first run"; fi

  echo
  echo "${BOLD}iOS${RESET}"
  if [[ "$(uname -s)" != "Darwin" ]]; then
    check "macOS" false "iOS apps can only be built on a Mac"
  else
    if have xcodebuild; then check "Xcode" true "$(xcodebuild -version 2>/dev/null | head -n 1)"
    else check "Xcode" false "install it from the Mac App Store"; fi
    if have pod; then check "CocoaPods" true "$(pod --version 2>/dev/null)"
    else check "CocoaPods" false "brew install cocoapods"; fi
  fi

  echo
  echo "${BOLD}Android${RESET}"
  if have java; then check "Java" true "$(java -version 2>&1 | grep -i version | head -n 1)"
  else check "Java" false "install JDK 17 (it comes with Android Studio)"; fi
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [[ -z "$sdk" ]]; then
    local candidate
    for candidate in "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
      if [[ -d "$candidate" ]]; then sdk="$candidate"; break; fi
    done
  fi
  if [[ -n "$sdk" && -d "$sdk" ]]; then
    check "Android SDK" true "$sdk"
    if [[ -x "$sdk/platform-tools/adb" ]] || have adb; then check "adb" true ""
    else check "adb" false "install 'Android SDK Platform-Tools' in Android Studio"; fi
  else
    check "Android SDK" false "install Android Studio, or set ANDROID_HOME"
  fi

  echo
  echo "Next: ./run.sh ios   |   ./run.sh android   |   ./run.sh react-native ios"
}

# ------------------------------------------------------------------- main

COMMAND="${1:-help}"
if [[ $# -gt 0 ]]; then shift; fi

case "$COMMAND" in
  doctor)        cmd_doctor ;;
  worker)        cmd_worker "$@" ;;
  ios)           cmd_ios "$@" ;;
  android)       cmd_android "$@" ;;
  react-native)  cmd_react_native "$@" ;;
  stop)          stop_worker ;;
  help|-h|--help) usage ;;
  *)             usage; echo; die "unknown command: $COMMAND" ;;
esac
